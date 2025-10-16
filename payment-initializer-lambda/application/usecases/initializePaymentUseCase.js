import { randomUUID } from "crypto";

export const createInitializePaymentUseCase = (cardRepository, messageBroker) => {
  return {
    execute: async (paymentData) => {
      // 1. Validamos la nueva estructura: necesitamos cardId y el objeto service.
      const { cardId, service } = paymentData;
      if (!cardId || !service || !service.precio_mensual || !service.proveedor || !service.email) {
        throw new Error('Faltan parámetros: cardId y un objeto service completo son requeridos.');
      }

      // 2. Verificamos que la tarjeta exista.
      const card = await cardRepository.getCardById(cardId);
      if (!card) {
        throw new Error('La tarjeta especificada no existe.');
      }
      
      // 3. Creamos el payload COMPLETO para enviarlo a la siguiente etapa.
      const traceId = randomUUID();
      const messagePayload = {
        traceId,
        cardId,
        userId: card.user_id, // Obtenemos el userId desde la tarjeta
        service, // Pasamos el objeto service completo
      };

      console.log('[initializePaymentUseCase] Enviando payload con objeto service a SQS:', JSON.stringify(messagePayload, null, 2));

      // 4. Enviamos el payload.
      await messageBroker.sendInitialPaymentMessage(messagePayload);
      
      return traceId;
    }
  };
};