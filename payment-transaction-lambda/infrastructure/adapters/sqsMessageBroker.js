import { SQSClient, SendMessageCommand } from "@aws-sdk/client-sqs";

const sqsClient = new SQSClient({});
// Lee la variable de entorno que definimos en Terraform
const NOTIFICATION_QUEUE_URL = process.env.NOTIFICATION_QUEUE_URL;

/**
 * Envía el objeto de pago completo a la cola de notificaciones.
 * @param {object} paymentItem - El objeto completo de la transacción de pago.
 */

export const sendToNotificationQueue = async (paymentItem) => {
  if (!NOTIFICATION_QUEUE_URL) {
    throw new Error("La variable de entorno NOTIFICATION_QUEUE_URL no está configurada.");
  }
  
  console.log('[sqsMessageBroker] Enviando payload a la cola de notificaciones:', JSON.stringify(paymentItem, null, 2));

  const command = new SendMessageCommand({
    QueueUrl: NOTIFICATION_QUEUE_URL,
    MessageBody: JSON.stringify(paymentItem),
  });
  
  try {
    await sqsClient.send(command);
    console.log('[sqsMessageBroker] ✅ Mensaje enviado exitosamente a flow-queue');
  } catch (error) {
    console.error('[sqsMessageBroker] ❌ Error al enviar a flow-queue:', error);
    throw error;
  }
};
// 