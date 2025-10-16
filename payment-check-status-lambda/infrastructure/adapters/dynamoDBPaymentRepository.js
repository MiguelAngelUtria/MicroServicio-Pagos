import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, GetCommand } from "@aws-sdk/lib-dynamodb";

const ddbClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(ddbClient);
const PAYMENTS_TABLE_NAME = process.env.PAYMENTS_TABLE_NAME;

export const getPaymentByTraceId = async (traceId) => {
  const command = new GetCommand({
    TableName: PAYMENTS_TABLE_NAME,
    Key: { traceId },
  });
  const { Item } = await docClient.send(command);
  return Item;
};