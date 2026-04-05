# Backend + KHQR Integration

This repository contains a Node.js backend that proxies payment requests to a small Python KHQR service which in turn talks to the Bakong API.

Architecture
- Flutter App -> Node.js Backend (`backend/`) -> Python KHQR Service (`Payment/service.py`) -> Bakong API

Quick start

0. Run with Docker (backend + payment together)

```bash
cd ~/Desktop/Backend
docker compose up --build
```

Services:
- Backend API: `http://localhost:4001`
- Payment service: `http://localhost:5001`

Notes for Docker:
- Backend calls payment using `PYTHON_PAYMENT_URL=http://payment:5001` from `docker-compose.yml`.
- Backend loads database and JWT settings from `backend/.env`.
- To override token in Docker, set `KHQR_TOKEN` in your shell before running compose.

1. Python KHQR service (Payment folder)

```bash
cd ~/Desktop/Backend/Payment
source venv/bin/activate
export KHQR_TOKEN="<your_khqr_token_here>"
python service.py
```

By default the Python service listens on port `5000`.

2. Node backend

```bash
cd ~/Desktop/Backend/backend
# copy or create .env with MONGO_URI, JWT_SECRET, PORT (default 4000)
npm install
npm run dev
```

Environment variables
- `KHQR_TOKEN` — token used by the Python KHQR client (set when running `service.py`)
- `PYTHON_PAYMENT_URL` — optional, default `http://localhost:5000` (Node will proxy requests here)
- `MONGO_URI`, `JWT_SECRET`, `PORT` — standard backend vars

Example request payloads

1) Create QR (Node endpoint)

POST http://localhost:4000/api/payments/charge

Headers:
- `Authorization: Bearer <jwt>` (required by `auth` middleware)
- `Content-Type: application/json`

Body (JSON):

{
  "bank_account": "keimhean_houn@bkrt",
  "merchant_name": "Keimhean Store",
  "merchant_city": "Phnom Penh",
  "amount": 1000,
  "currency": "KHR",
  "store_label": "Keimhean Houn Store",
  "phone_number": "+85510370044",
  "bill_number": "TRX0002",
  "terminal_label": "Mobileapp",
  "static": false
}

Example curl (create QR):

```bash
curl -X POST "http://localhost:4000/api/payments/charge" \
  -H "Authorization: Bearer <jwt>" \
  -H "Content-Type: application/json" \
  -d '{"bank_account":"keimhean_houn@bkrt","merchant_name":"Keimhean Store","merchant_city":"Phnom Penh","amount":1000,"currency":"KHR","store_label":"Keimhean Houn Store","phone_number":"+85510370044","bill_number":"TRX0002","terminal_label":"Mobileapp","static":false}'
```

2) Check payment status (Node endpoint)

GET http://localhost:4000/api/payments/check?md5=<md5>

Headers:
- `Authorization: Bearer <jwt>`

Example curl (check):

```bash
curl -X GET "http://localhost:4000/api/payments/check?md5=a51a61c2a3067ceaf721509b497537f5" \
  -H "Authorization: Bearer <jwt>"
```

3) Direct Python service examples (useful for debugging)

Create QR directly:

```bash
curl -X POST "http://localhost:5000/create_qr" \
  -H "Content-Type: application/json" \
  -d '{"bank_account":"keimhean_houn@bkrt","merchant_name":"Keimhean Store","merchant_city":"Phnom Penh","amount":1000,"currency":"KHR"}'
```

Check payment directly:

```bash
curl -X GET "http://localhost:5000/get_payment?md5=a51a61c2a3067ceaf721509b497537f5"
```

Notes & next steps
- Add `requirements.txt` for the Python service (pip freeze > requirements.txt) and `backend/requirements.txt` if desired.
- Consider adding API validation and improved error handling for production.

File references
- Node backend routes: [backend/routes/paymentRoutes.js](backend/routes/paymentRoutes.js)
- Python service: [Payment/service.py](Payment/service.py)