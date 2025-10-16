import * as paymentRepository from './infrastructure/adapters/dynamoDBPaymentRepository.js';
import { createGetPaymentStatusUseCase } from './application/usecases/getPaymentStatusUseCase.js';

const getPaymentStatusUseCase = createGetPaymentStatusUseCase(paymentRepository);

export const handler = async (event) => {
  try {
    const traceId = event.pathParameters?.traceId;
    const result = await getPaymentStatusUseCase.execute(traceId);
    return {
      statusCode: 200,
      headers: { 'Access-Control-Allow-Origin': '*' },
      body: JSON.stringify(result),
    };
  } catch (error) {
    console.error("Error:", error);
    return {
      statusCode: error.message.includes('encontrado') ? 404 : 400,
      body: JSON.stringify({ error: error.message }),
    };
  }
};