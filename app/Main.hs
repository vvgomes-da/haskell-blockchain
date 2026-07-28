{-# LANGUAGE DeriveAnyClass #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Data.Aeson (FromJSON, ToJSON, encode, object, (.=))
import Data.ByteString.Lazy qualified as BL
import Data.Digest.Pure.SHA (sha256, showDigest)
import Data.IORef (atomicModifyIORef', newIORef, readIORef)
import Data.Text (Text, isPrefixOf)
import Data.Text qualified as T
import Data.Text.Encoding (encodeUtf8)
import Data.Time.Clock (getCurrentTime)
import Data.Time.Format.ISO8601 (iso8601Show)
import GHC.Generics (Generic)
import Web.Scotty

data Transaction = Transaction
  { sender :: Text,
    recipient :: Text,
    amount :: Int
  }
  deriving (Show, Eq, Generic, ToJSON, FromJSON)

data Block = Block
  { index :: Int,
    timestamp :: Text,
    transactions :: [Transaction],
    previousHash :: Maybe Text,
    proof :: Int
  }
  deriving (Show, Eq, Generic, ToJSON, FromJSON)

data Blockchain = Blockchain
  { chain :: [Block],
    pendingTransactions :: [Transaction]
  }
  deriving (Show, Eq, Generic, ToJSON, FromJSON)

hashBlock :: Block -> Text
hashBlock = T.pack . showDigest . sha256 . encode

hashString :: Text -> Text
hashString = T.pack . showDigest . sha256 . BL.fromStrict . encodeUtf8

lastBlock :: Blockchain -> Block
lastBlock = last . chain

newTransaction :: Transaction -> Blockchain -> (Int, Blockchain)
newTransaction tx bc =
  let txs = pendingTransactions bc ++ [tx]
      newbc = bc {pendingTransactions = txs}
   in (index (lastBlock bc) + 1, newbc)

validProof :: Int -> Int -> Bool
validProof lp p = "0000" `isPrefixOf` hashString (T.pack (show lp ++ show p))

proofOfWork :: Int -> Int
proofOfWork lastProof = go 0
  where
    go p
      | validProof lastProof p = p
      | otherwise = go (p + 1)

newBlock :: Text -> Int -> Blockchain -> (Block, Blockchain)
newBlock ts proof bc =
  let b =
        Block
          { index = length (chain bc) + 1,
            timestamp = ts,
            transactions = pendingTransactions bc,
            previousHash = Just $ hashBlock (lastBlock bc),
            proof = proof
          }
      newbc = bc {chain = chain bc ++ [b], pendingTransactions = []}
   in (b, newbc)

genesisBlock :: Block
genesisBlock =
  Block
    { index = 1,
      timestamp = "2026-07-28T00:00:00Z",
      transactions = [],
      previousHash = Nothing,
      proof = 100
    }

initialBlockchain :: Blockchain
initialBlockchain = Blockchain {chain = [genesisBlock], pendingTransactions = []}

main :: IO ()
main = do
  ref <- newIORef initialBlockchain
  scotty 3000 $ do
    get "/chain" $ do
      bc <- liftIO $ readIORef ref
      json $ chain bc

    post "/transactions" $ do
      tx <- jsonData
      idx <- liftIO $
        atomicModifyIORef' ref $ \bc ->
          let (i, newbc) = newTransaction tx bc
           in (newbc, i)
      json $ object ["index" .= idx]

    post "/mine" $ do
      now <- liftIO getCurrentTime
      let ts = T.pack (iso8601Show now)
      block <- liftIO $ atomicModifyIORef' ref $ \bc ->
        let lastProof = proof (lastBlock bc)
            newProof = proofOfWork lastProof
            reward = Transaction "0" "node" 1
            bcWithTx = bc {pendingTransactions = pendingTransactions bc ++ [reward]}
            (b, newbc) = newBlock ts newProof bcWithTx
         in (newbc, b)
      json block
