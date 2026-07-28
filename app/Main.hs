{-# LANGUAGE DeriveAnyClass #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Data.Aeson (FromJSON, ToJSON, encode)
import Data.Digest.Pure.SHA (sha256, showDigest)
import Data.Text (Text)
import Data.Text qualified as T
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
    previousHash :: Text,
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

lastBlock :: Blockchain -> Block
lastBlock = last . chain

newTransaction :: Transaction -> Blockchain -> (Int, Blockchain)
newTransaction tx bc =
  let updatedPending = pendingTransactions bc ++ [tx]
      updatedBlockchain = bc {pendingTransactions = updatedPending}
   in (index (lastBlock bc) + 1, updatedBlockchain)

main :: IO ()
main = scotty 3000 $ do
  get "/hello" $ text "Hello from Haskell!"
