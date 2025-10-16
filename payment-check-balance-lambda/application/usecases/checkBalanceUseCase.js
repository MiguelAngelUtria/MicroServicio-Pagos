export const createCheckBalanceUseCase = (paymentRepository, cardRepository, messageBroker) => {
  return {
    execute: async (traceId) => {
      const paymentItem = await paymentRepository.getPaymentByTraceId(traceId);
      if (!paymentItem) {
        throw new Error(`Pago no encontrado con traceId: ${traceId}`);
      }

      // 1. Extraemos el monto a pagar desde DENTRO del objeto service.
      const amountToPay = paymentItem.service?.precio_mensual;
      const cardId = paymentItem.cardId;

      console.log(`[CheckBalance] TraceID: ${traceId} - Intentando pagar: ${amountToPay}`);

      if (!amountToPay) {
        throw new Error(`El monto (service.precio_mensual) es inválido o cero.`);
      }

      const cardItem = await cardRepository.getCardById(cardId);
      if (!cardItem) {
        throw new Error(`Tarjeta no encontrada con ID: ${cardId}`);
      }
      
      const currentBalance = cardItem.balance || 0;
      
      console.log(`[CheckBalance] Comparando: Saldo (${currentBalance}) >= Monto (${amountToPay})`);

      if (currentBalance >= amountToPay) {
        await paymentRepository.updatePaymentStatus(traceId, 'IN_PROGRESS');
        // Enviamos el objeto 'paymentItem' COMPLETO a la siguiente etapa.
        await messageBroker.sendToTransactionQueue(paymentItem);
      } else {
        const errorMessage = "La cuenta no tiene saldo disponible.";
        await paymentRepository.updatePaymentStatus(traceId, 'FAILED', errorMessage);
      }
    }
  };
};