import axios from "axios";
const PURCHASE_API_URL = process.env.PURCHASE_API_URL;

export const executePurchase = async (payload) => {
  try {
    await axios.post(PURCHASE_API_URL, payload);
    return { success: true };
  } catch (error) {
    let errorMessage = 'Error en API de compra';
    if (axios.isAxiosError(error) && error.response) {
      errorMessage = JSON.stringify(error.response.data);
    }
    return { success: false, error: errorMessage };
  }
};
//