from flask import Flask, request, jsonify
from flask_cors import CORS
from bakong_khqr import KHQR
from dotenv import load_dotenv
import os
import hashlib
import logging

load_dotenv()

logging.basicConfig(level=logging.INFO)

app = Flask(__name__)
CORS(app)

# Load token from env, fallback to embedded token if necessary
KHQR_TOKEN = os.environ.get("KHQR_TOKEN") or "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJkYXRhIjp7ImlkIjoiNzE5NGY0OWYzZjQ0NDE5OSJ9LCJpYXQiOjE3NzQzNDQzNjksImV4cCI6MTc4MjEyMDM2OX0.CfLQkj5u0KC1P3FEAGDLWRz0uAi3VZZJhAo_W9qtIyw"

khqr = KHQR(KHQR_TOKEN)


# Create QR API
@app.route("/create_qr", methods=["POST"])
def create_qr():
    data = request.get_json() or {}

    try:
        amount = data.get("amount", 1000)

        qr = khqr.create_qr(
            bank_account=data.get("bank_account", "keimhean_houn@bkrt"),
            merchant_name=data.get("merchant_name", "Keimhean Store"),
            merchant_city=data.get("merchant_city", "Phnom Penh"),
            amount=amount,
            currency=data.get("currency", "KHR"),
            store_label=data.get("store_label", "Keimhean Store"),
            phone_number=data.get("phone_number", "+85510370044"),
            bill_number=data.get("bill_number", "TRX0002"),
            terminal_label=data.get("terminal_label", "Mobileapp"),
            static=data.get("static", False)
        )

        # Try to compute md5 for the QR
        md5 = None
        try:
            if hasattr(khqr, "generate_md5"):
                md5 = khqr.generate_md5(qr)
            else:
                # fallback to hashing string representation
                md5 = hashlib.md5(str(qr).encode("utf-8")).hexdigest()
        except Exception:
            md5 = None

        logging.info(f"QR created for amount {amount}")

        return jsonify({
            "qr": qr,
            "md5": md5
        }), 200

    except Exception as e:
        logging.exception("Failed to create QR")
        return jsonify({"error": str(e)}), 500



#  Check Payment API
@app.route("/get_payment", methods=["GET"])
def get_payment():
    md5 = request.args.get("md5")

    if not md5:
        return jsonify({"error": "md5 required"}), 400

    try:
        result = khqr.get_payment(md5=md5)
        return jsonify({"result": result}), 200
    except Exception as e:
        logging.exception("Payment check failed")
        return jsonify({"error": str(e)}), 500


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5001))
    app.run(host="0.0.0.0", port=port)