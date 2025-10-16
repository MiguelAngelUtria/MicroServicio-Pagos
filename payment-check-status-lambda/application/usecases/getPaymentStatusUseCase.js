export const createGetPaymentStatusUseCase = (paymentRepository) => {
  return {
    execute: async (traceId) => {
      if (!traceId) {
        throw new Error('Falta el traceId en la ruta.');
      }
      const paymentItem = await paymentRepository.getPaymentByTraceId(traceId);
      if (!paymentItem) {
        throw new Error('Pago no encontrado.');
      }
      return {
        status: paymentItem.status,
        error: paymentItem.error || null,
      };
    }
  };
};