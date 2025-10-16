import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, GetCommand } from "@aws-sdk/lib-dynamodb";

const ddbClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(ddbClient);
const CARDS_TABLE_NAME = process.env.CARDS_TABLE_NAME;

export const getCardById = async (cardId) => {
  const command = new GetCommand({
    TableName: CARDS_TABLE_NAME,
    Key: { uuid: cardId },
  });
  const { Item } = await docClient.send(command);
  return Item;
};