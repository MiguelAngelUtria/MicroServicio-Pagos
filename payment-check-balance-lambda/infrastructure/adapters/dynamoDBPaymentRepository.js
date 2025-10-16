import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, GetCommand, UpdateCommand } from "@aws-sdk/lib-dynamodb";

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

export const updatePaymentStatus = async (traceId, status, error = null) => {
  const command = new UpdateCommand({
    TableName: PAYMENTS_TABLE_NAME,
    Key: { traceId },
    UpdateExpression: "SET #st = :s" + (error ? ", #err = :e" : ""),
    ExpressionAttributeNames: {
      '#st': 'status',
      ...(error && { '#err': 'error' }),
    },
    ExpressionAttributeValues: {
      ':s': status,
      ...(error && { ':e': error }),
    },
  });
  await docClient.send(command);
};