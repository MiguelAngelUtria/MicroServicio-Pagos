// Asegúrate de que 'messageBroker' sea una dependencia inyectada
export const createExecuteTransactionUseCase = (paymentRepository, purchaseApi, messageBroker) => {
  return {
    execute: async (paymentData) => {
      // Extraemos todos los datos que necesitamos del objeto de entrada

      const { traceId, cardId, service, userId } = paymentData;
      const { precio_mensual: amount, proveedor: merchant, email, servicio, plan } = service || {};

      console.log(`[ExecuteTransaction] Iniciando transacción final para traceId: ${traceId}`);

      const apiPayload = { merchant, cardId, amount, email };

      if (!cardId || !amount || !merchant || !email) {
        throw new Error('Faltan datos en el payload final para ejecutar la compra.');
      }

      const result = await purchaseApi.executePurchase(apiPayload);
      
      if (result.success) {
        await paymentRepository.updatePaymentStatus(traceId, 'COMPLETED');
        console.log(`[ExecuteTransaction] Pago completado para traceId: ${traceId}`);
        
        try {
          // 1. Creamos el payload de notificación con la estructura exacta que espera tu compañero.

          const notificationPayload = {
            traceId: traceId,
            userId: userId,
            email: email,
            status: "FINISH", // Usamos 'FINISH' como él lo especificó
            service: {
              servicio: servicio,
              plan: plan
            }
          };

          // 2. Enviamos el nuevo payload.

          await messageBroker.sendToNotificationQueue(notificationPayload);
          console.log(`[ExecuteTransaction] Mensaje de notificación enviado con formato correcto para traceId: ${traceId}`);
          
        } catch (error) {
          console.error("[ExecuteTransaction] ¡ERROR! No se pudo enviar el mensaje de notificación:", error);
        }

      } else {
        const errorMessage = result.error || "Error desconocido en la API de compra.";
        await paymentRepository.updatePaymentStatus(traceId, 'FAILED', errorMessage);
      }
    }
  };
  //fin de la ejecucion 
};