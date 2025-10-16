import * as paymentRepository from './infrastructure/adapters/dynamoDBPaymentRepository.js';
import * as messageBroker from './infrastructure/adapters/sqsMessageBroker.js';
// 👇 LA CORRECCIÓN ESTÁ EN ESTA LÍNEA 👇
import { createStartPaymentUseCase } from './application/usecases/startPaymentUseCase.js';

const startPaymentUseCase = createStartPaymentUseCase(paymentRepository, messageBroker);

export const handler = async (event) => {
  console.log('[PaymentStart Handler] Evento recibido:', JSON.stringify(event, null, 2));

  const processingPromises = event.Records.map(async (record) => {
    try {
      const paymentData = JSON.parse(record.body);
      console.log('[PaymentStart Handler] Procesando paymentData:', JSON.stringify(paymentData, null, 2));
      
      await startPaymentUseCase.execute(paymentData);
    } catch (error) {
      console.error('[PaymentStart Handler] Error procesando un mensaje:', error);
      // Lanzamos el error de nuevo para que SQS sepa que la ejecución falló y pueda reintentar.
      throw error;
    }
  });

  await Promise.all(processingPromises);
};