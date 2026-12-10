# Login cURL Example

This project uses **OTP-based authentication** for company login. The flow is:

## 1. Send OTP (initiate login)
```bash
curl -X POST https://your-api-domain.com/auth/login/company/send-otp \
  -H "Content-Type: application/json" \
  -d '{"phone":"+919876543210"}'
```

## 2. Verify OTP (complete login)
```bash
curl -X POST https://your-api-domain.com/auth/login/company/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"phone":"+919876543210","otp":"123456"}'
```

## Response
Successful verification returns:
```json
{
  "success": true,
  "data": {
    "accessToken": "your_jwt_token_here",
    "refreshToken": "your_refresh_token_here",
    "user": {
      "id": "1",
      "fullName": "Alex Rivera",
      "phone": "+919876543210"
    },
    "company": {
      "id": "1",
      "name": "BuildHire Construction",
      "phone": "+919876543210"
    },
    "isProfileComplete": true
  },
  "error": null
}
```

## Usage Notes
- Replace `https://your-api-domain.com` with your actual backend URL
- The phone format expected is `+91...` (Indian format based on the codebase)
- OTP is typically sent via SMS after step 1
- Tokens returned should be stored securely and used as `Authorization: Bearer <accessToken>` header for subsequent API calls