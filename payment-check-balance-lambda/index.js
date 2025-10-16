import * as paymentRepository from './infrastructure/adapters/dynamoDBPaymentRepository.js';
import * as cardRepository from './infrastructure/adapters/dynamoDBCardRepository.js';
import * as messageBroker from './infrastructure/adapters/sqsMessageBroker.js';
import { createCheckBalanceUseCase } from './application/usecases/checkBalanceUseCase.js';

const sleep = (ms) => new Promise(resolve => setTimeout(resolve, ms));
const checkBalanceUseCase = createCheckBalanceUseCase(paymentRepository, cardRepository, messageBroker);

export const handler = async (event) => {
  for (const record of event.Records) {
    try {
      await sleep(5000);
      const { traceId } = JSON.parse(record.body);
      await checkBalanceUseCase.execute(traceId);
    } catch (error) {
      console.error("Error procesando el mensaje:", error);
    }
  }
  return { statusCode: 200, body: 'Procesado exitosamente' };
};