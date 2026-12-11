const axios = require('axios');
const FormData = require('form-data');

// UPLOAD PDF TO WHATSAPP MEDIA
const uploadWhatsAppMedia = async (pdfBuffer, fileName) => {
  try {
    const form = new FormData();

    form.append('messaging_product', 'whatsapp');

    form.append('file', pdfBuffer, {
      filename: fileName,
      contentType: 'application/pdf',
    });

    const response = await axios.post(
      `https://graph.facebook.com/v23.0/${process.env.WHATSAPP_PHONE_NUMBER_ID}/media`,
      form,
      {
        headers: {
          Authorization: `Bearer ${process.env.WHATSAPP_ACCESS_TOKEN}`,
          ...form.getHeaders(),
        },
      }
    );

    return response.data.id;
  } catch (error) {
    console.error(
      'WhatsApp Media Upload Error:',
      error.response?.data || error.message
    );

    throw error;
  }
};

// SEND PDF DOCUMENT TO CUSTOMER
const sendWhatsAppDocument = async (to, pdfBuffer, fileName) => {
  try {

    console.log('WhatsApp recipient number:', to);
    const mediaId = await uploadWhatsAppMedia(
      pdfBuffer,
      fileName
    );

    const response = await axios.post(
      `https://graph.facebook.com/v23.0/${process.env.WHATSAPP_PHONE_NUMBER_ID}/messages`,
      {
        messaging_product: 'whatsapp',
        recipient_type: 'individual',
        to,
        type: 'document',
        document: {
          id: mediaId,
          filename: fileName,
        },
      },
      {
        headers: {
          Authorization: `Bearer ${process.env.WHATSAPP_ACCESS_TOKEN}`,
          'Content-Type': 'application/json',
        },
      }
    );

    return response.data;
  } catch (error) {
    console.error(
      'WhatsApp API Error:',
      error.response?.data || error.message
    );

    throw error;
  }
};

module.exports = {
  uploadWhatsAppMedia,
  sendWhatsAppDocument,
};