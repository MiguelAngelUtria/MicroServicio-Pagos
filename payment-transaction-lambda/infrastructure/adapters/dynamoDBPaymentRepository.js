import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient, GetCommand, UpdateCommand } from "@aws-sdk/lib-dynamodb";

const ddbClient = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(ddbClient);
const PAYMENTS_TABLE_NAME = process.env.PAYMENTS_TABLE_NAME;

/**
 * (CORREGIDO) Busca un pago en la tabla usando solo el traceId.
 * Esta función ahora maneja el caso en que recibe el objeto de pago completo.
 */

export const getPaymentByTraceId = async (paymentData) => {
  // Extraemos el traceId del objeto de datos.
  const traceId = paymentData.traceId;
  console.log(`[dynamoDBPaymentRepository] Buscando pago con traceId: ${traceId}`);

  const command = new GetCommand({
    TableName: PAYMENTS_TABLE_NAME,
    // (LA CORRECCIÓN) La llave ahora se construye correctamente solo con el traceId.
    Key: {
      traceId: traceId,
    },
  });

  const { Item } = await docClient.send(command);
  return Item;
};

/**
 * Actualiza el estado de un pago en la tabla.
 */

export const updatePaymentStatus = async (traceId, status, error = null) => {
  console.log(`[dynamoDBPaymentRepository] Actualizando estado a '${status}' para traceId: ${traceId}`);
  
  const command = new UpdateCommand({
    TableName: PAYMENTS_TABLE_NAME,
    Key: {
      traceId: traceId,
    },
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
//