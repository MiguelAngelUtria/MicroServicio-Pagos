import * as cardRepository from './infrastructure/adapters/dynamoDBCardRepository.js';
import * as messageBroker from './infrastructure/adapters/sqsMessageBroker.js';
import { createInitializePaymentUseCase } from './application/usecases/initializePaymentUseCase.js';

const initializePaymentUseCase = createInitializePaymentUseCase(cardRepository, messageBroker);

export const handler = async (event) => {
  try {
    const body = JSON.parse(event.body || '{}');
    const traceId = await initializePaymentUseCase.execute(body);

    return {
      statusCode: 202,
      headers: { 'Access-Control-Allow-Origin': '*' },
      body: JSON.stringify({ traceId }),
    };
  } catch (error) {
    console.error("Error en el handler de Initializer:", error);
    return {
      statusCode: 400,
      // 👇 LA CORRECCIÓN ESTÁ AQUÍ 👇
      headers: { 'Access-Control-Allow-Origin': '*' },
      body: JSON.stringify({ error: error.message }),
    };
  }
};