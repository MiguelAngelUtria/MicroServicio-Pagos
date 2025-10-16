export const createStartPaymentUseCase = (paymentRepository, messageBroker) => {
  return {
    execute: async (paymentData) => {
      console.log('[Paso 1 - UseCase] Ejecución iniciada con datos.');
      
      await paymentRepository.createInitialPayment(paymentData);
      
      console.log('[Paso 2 - UseCase] El pago se guardó en DynamoDB. Ahora, intentando enviar a SQS.');
      
      await messageBroker.sendToBalanceQueue(paymentData);
      
      console.log('[Paso 3 - UseCase] La llamada a SQS se completó sin errores.');
    }
  };
};