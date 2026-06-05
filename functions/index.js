const functions = require("firebase-functions");
const axios = require("axios");

// Pastikan anda sudah jalankan: firebase functions:config:set toyyibpay.secretkey="cmxm0i8h-..."
const secretKey = functions.config().toyyibpay.secretkey;

exports.createBill = functions.https.onRequest(async (req, res) => {
    try {
        // Tukar 'req.body' kepada 'req.body' yang sesuai. 
        // Jika anda hantar dari Flutter sebagai JSON, ini sudah betul.
        const { amount, name, email, phone, externalRefNo } = req.body;

        const response = await axios.post("https://toyyibpay.com/index.php/api/createBill", {
            userSecretKey: secretKey,
            categoryCode: "z1xophgo", 
            billName: "Maobulous Deposit",
            billDescription: "Maobulous Deposit Payment",
            billPriceSetting: "1",
            billPayorInfo: "1",
            billAmount: amount, 
            billExternalReferenceNo: externalRefNo,
            billTo: name,
            billEmail: email,
            billPhone: phone,
            billReturnUrl: "maobulous://success",
            billCallbackUrl: "https://us-central1-project-id.cloudfunctions.net/updatePayment"
        });

        // ToyyibPay biasanya hantar respon dalam bentuk Array, jadi response.data[0] adalah tepat.
        res.json({ success: true, billCode: response.data[0].BillCode });
    } catch (error) {
        console.error("Error creating bill:", error);
        res.status(500).json({ success: false, message: error.message });
    }
});