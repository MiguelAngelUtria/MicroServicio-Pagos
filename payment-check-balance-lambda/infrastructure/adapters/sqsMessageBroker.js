import { SQSClient, SendMessageCommand } from "@aws-sdk/client-sqs";

const sqsClient = new SQSClient({});
// Es una buena práctica usar nombres de variables de entorno específicos.
const TRANSACTION_QUEUE_URL = process.env.TRANSACTION_QUEUE_URL;

/**
 * (CORREGIDO) Envía el objeto de pago COMPLETO a la siguiente cola SQS.
 * @param {object} paymentItem - El objeto completo de la transacción de pago.
 */
export const sendToTransactionQueue = async (paymentItem) => {
  if (!TRANSACTION_QUEUE_URL) {
    throw new Error("La variable de entorno TRANSACTION_QUEUE_URL no está configurada.");
  }
  
  console.log('[sqsMessageBroker] Enviando payload completo a la cola de transacciones:', JSON.stringify(paymentItem, null, 2));

  const command = new SendMessageCommand({
    QueueUrl: TRANSACTION_QUEUE_URL,
    // (LA CORRECCIÓN) Stringify del objeto completo, no solo del traceId.
    MessageBody: JSON.stringify(paymentItem),
  });
  
  await sqsClient.send(command);
};