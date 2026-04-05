from bakong_khqr import KHQR


khqr = KHQR("eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJkYXRhIjp7ImlkIjoiNzE5NGY0OWYzZjQ0NDE5OSJ9LCJpYXQiOjE3NzQzNDQzNjksImV4cCI6MTc4MjEyMDM2OX0.CfLQkj5u0KC1P3FEAGDLWRz0uAi3VZZJhAo_W9qtIyw")

qr = khqr.create_qr(
    bank_account="keimhean_houn@bkrt",
    merchant_name="Keimhean Store",
    merchant_city="Phnom Penh",
    amount=2000,
    currency="KHR",
    store_label="Keimhean Houn Store",
    phone_number="+85510370044",
    bill_number="TRX0003",
    terminal_label="Mobileapp",
    static=False

)
#print("Item QR : ", qr)


#deeplink = khqr.generate_deeplink(
 #   qr=qr,
  #  callback="https://keimheanstore.com/callback",
   # appIconUrl="https://keimheanstore.com/icon.png",
    #appName="Keimhean Store"
#)
#print("Deeplink : ", deeplink)

# Check  Transaction Status
#md5_item = khqr.generate_md5(qr)
#print("MD5 Item", md5_item)

#result_transaction = khqr.check_payment(md5_item)
#print("Is Paid?", result_transaction)

print("MD5 : ", "a51a61c2a3067ceaf721509b497537f5")

check_result = khqr.get_payment(
    md5="a51a61c2a3067ceaf721509b497537f5",
    )

print("Is Paid?", check_result)