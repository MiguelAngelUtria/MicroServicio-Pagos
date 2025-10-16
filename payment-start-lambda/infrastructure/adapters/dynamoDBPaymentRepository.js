import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, PutCommand } from "@aws-sdk/lib-dynamodb";

const ddbClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(ddbClient);
const PAYMENTS_TABLE_NAME = process.env.PAYMENTS_TABLE_NAME;

export const createInitialPayment = async (paymentData) => {
  // Extraemos los datos, incluyendo el objeto 'service'.
  const { traceId, userId, cardId, service } = paymentData;

  const paymentItem = {
    traceId,
    userId,
    cardId,
    service, // <-- Guardamos el objeto service completo
    status: 'INITIAL',
    createdAt: new Date().toISOString(),
  };

  console.log('[dynamoDBPaymentRepository] Guardando item con objeto service:', JSON.stringify(paymentItem, null, 2));
  
  const command = new PutCommand({
    TableName: PAYMENTS_TABLE_NAME,
    Item: paymentItem,
  });

  await docClient.send(command);

  return paymentItem;
};