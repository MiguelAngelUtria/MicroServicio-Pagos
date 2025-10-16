import * as paymentRepository from './infrastructure/adapters/dynamoDBPaymentRepository.js';
import * as purchaseApi from './infrastructure/adapters/purchaseApiAdapter.js';
import * as messageBroker from './infrastructure/adapters/sqsMessageBroker.js'; // Importamos el messageBroker
import { createExecuteTransactionUseCase } from './application/usecases/executeTransactionUseCase.js';

// Creamos las instancias UNA SOLA VEZ, fuera del handler, para reutilizarlas.
const executeTransactionUseCase = createExecuteTransactionUseCase(paymentRepository, purchaseApi, messageBroker);

export const handler = async (event) => {
  console.log('[PaymentTransaction Handler] Evento recibido:', JSON.stringify(event, null, 2));

  const processingPromises = event.Records.map(async (record) => {
    try {
      const paymentData = JSON.parse(record.body);
      console.log('[PaymentTransaction Handler] Procesando paymentData:', JSON.stringify(paymentData, null, 2));
      
      await executeTransactionUseCase.execute(paymentData);

    } catch (error) {
      console.error('[PaymentTransaction Handler] Error procesando un mensaje:', error);
      // Lanzamos el error para que SQS sepa que la ejecución falló y pueda reintentar.
      throw error;
    }
  });

  await Promise.all(processingPromises);
};