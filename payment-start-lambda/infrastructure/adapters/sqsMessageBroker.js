import { SQSClient, SendMessageCommand } from "@aws-sdk/client-sqs";

const sqsClient = new SQSClient({});
const CHECK_BALANCE_QUEUE_URL = process.env.CHECK_BALANCE_QUEUE_URL;

export const sendToBalanceQueue = async (paymentItem) => {
  if (!CHECK_BALANCE_QUEUE_URL) {
    console.error('[Paso 2.1 - SQS Broker] ¡ERROR! La variable de entorno CHECK_BALANCE_QUEUE_URL no está configurada.');
    throw new Error("La URL de la cola de destino no está configurada.");
  }
  
  console.log(`[Paso 2.2 - SQS Broker] Preparando mensaje para enviar a la cola: ${CHECK_BALANCE_QUEUE_URL}`);
  
  const command = new SendMessageCommand({
    QueueUrl: CHECK_BALANCE_QUEUE_URL,
    MessageBody: JSON.stringify(paymentItem),
  });
  
  try {
    await sqsClient.send(command);
    console.log('[Paso 2.3 - SQS Broker] ¡Éxito! El comando sqs.send() se ejecutó.');
  } catch (error) {
    console.error('[Paso 2.4 - SQS Broker] ¡ERROR AL ENVIAR A SQS!', error);
    throw error; // Volvemos a lanzar el error para que la Lambda falle
  }
};