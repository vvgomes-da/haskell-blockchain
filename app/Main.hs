{-# LANGUAGE DeriveAnyClass #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Data.Aeson (FromJSON, ToJSON)
import Data.Text (Text)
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

main :: IO ()
main = scotty 3000 $ do
  get "/hello" $ text "Hello from Haskell!"
