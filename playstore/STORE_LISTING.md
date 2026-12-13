# Google Play Store Submission Kit — AMAL Market Link

This document contains every copy-paste field, asset specification, Data Safety answer, Content Rating answer, and signing detail required to publish **AMAL Market Link** (`com.ahmadmarketlink.amal_marketplace`) on Google Play Console.

---

## 1. App Identity & Listing Copy

- **Package Name (Application ID):** `com.ahmadmarketlink.amal_marketplace`
- **App Name (max 30 chars):** `AMAL Market Link` *(16 chars)*
- **Short Description (max 80 chars):**  
  `Shop fashion, electronics & essentials across Nigeria with fast delivery.` *(73 chars)*
- **Category:** `Shopping`
- **Default Language:** `English (United States)` or `English (United Kingdom)`
- **App or Game:** `App`
- **Free or Paid:** `Free`
- **Contact Email:** `imamahmadumar9@gmail.com`
- **Contact Phone:** `+2348100150575`
- **Website:** `https://amal-market-place.lovable.app`
- **Privacy Policy URL:** Host `playstore/PRIVACY_POLICY.md` at `https://amal-market-place.lovable.app/privacy` (or link directly to the hosted Privacy Policy page; the full policy is also viewable in-app under **Account → Privacy Policy**).

### Full Description (max 4,000 chars)
```text
Welcome to AMAL Market Link — Nigeria's trusted mobile marketplace built for fast, effortless shopping from Jimeta-Yola to every state across Nigeria.

Discover curated fashion, electronics, accessories, beauty essentials, and everyday products from verified sellers — all in one clean, mobile-first shopping app.

WHY SHOP ON AMAL?
• Instant Product Discovery — Browse products immediately on the home screen, explore categories, check daily deals, and get smart recommendations tailored to what you view and search.
• Visual Camera Search — Snap or upload a photo to find similar items in the AMAL catalog.
• Interactive Product Previews — View multi-photo auto-sliding product galleries, select exact colors and sizes, and share any product or seller shop straight to WhatsApp.
• Automatic Location-Based Delivery Fees — Enjoy free standard delivery in supported Adamawa zones (Yola North, Jimeta, Girei, Sangere FUTY) and transparent nationwide shipping across all 36 states and FCT Abuja.
• Flexible, Secure Checkout — Pay online with Paystack (card, bank transfer, USSD), choose Cash on Delivery, or place your order directly via WhatsApp.
• Real-Time Order Tracking — Follow every milestone from confirmation to delivery and receive instant order alerts.
• Multilingual Experience — Switch smoothly between English, Hausa, Yorùbá, and Igbo inside Account settings.
• Built for Sellers & Store Admins — Approved sellers can list products, upload photos directly from their phone, and manage inventory on the go.

VISIT AMAL MARKET LINK
• Main Office: Block F, Shop No. 250, Jimeta Ultra Modern Market, Adamawa State, Nigeria
• Branch Office: Block Q, Shop No. 70, Jimeta Ultra Modern Market, Adamawa State, Nigeria
• Support: imamahmadumar9@gmail.com | WhatsApp: +234 810 015 0575
```

---

## 2. Graphic Assets Ready in `playstore/`

| Play Console Slot | File | Exact Dimensions | Format |
| --- | --- | --- | --- |
| App icon | `playstore/icon-512x512.png` | `512 × 512 px` | PNG (32-bit) |
| Feature graphic | `playstore/feature-graphic-1024x500.png` | `1024 × 500 px` | PNG |
| Phone screenshots (2–8 required) | Capture on an Android phone/emulator (1080×2400 recommended): Home/Shop, Product Detail with color swatches, Cart/Checkout, Account/Orders, Visual Search | Min 320px, max 3840px, 9:16 | PNG/JPEG |

---

## 3. Release Artifact & Play App Signing

- **Upload Bundle:** `amal-v1.6.0.aab` (from GitHub Release `v1.6.0` or `build/app/outputs/bundle/release/app-release.aab`)
- **Version:** `1.6.0` (`versionCode = 7`)
- **Target SDK:** Android 15 / 16 (Flutter toolchain latest targetSdk, `minSdk` 24+)
- **Upload Key Certificate Fingerprints:**
  - **Alias:** `amal-upload`
  - **SHA-1:** `2E:78:A2:8A:F1:54:ED:6D:93:50:C7:AA:7B:95:E9:3D:05:63:16:05`
  - **SHA-256:** `B1:D5:0D:4A:51:29:EE:82:0F:78:9D:66:CC:81:C1:A3:E9:AB:23:46:AA:DE:D5:42:89:19:70:24:C1:C2:6F:7D`
- **Important:** When creating the app in Play Console, accept **Google Play App Signing** ("Let Google manage and protect your app signing key"). Never lose the upload keystore backed up securely offline.

### Release Notes ("What's new in this release")
```text
• Improved visual contrast and clean styling across cards, menus, dialogs, and product variant chips.
• Direct phone photo uploads (camera & gallery) for adding and editing products.
• Faster, more reliable order tracking and order detail views.
• Added in-app Privacy Policy and Account Deletion controls.
• Smoother in-app update prompts with clearer release summaries.
```

---

## 4. Play Console Policy Declarations

### A. Data Safety Form
- **Does your app collect or share any of the required user data types?** `Yes`
- **Is all of the user data collected by your app encrypted in transit?** `Yes` (HTTPS/TLS)
- **Do you provide a way for users to request that their data is deleted?** `Yes` (In-app under **Account → Profile → Delete account** AND via email `imamahmadumar9@gmail.com`)
- **Data Types Collected:**
  - **Personal info:** Name, Email address, Phone number, Address — *Collected* (App functionality, Account management, Customer support; Optional for browsing, required for checkout/account).
  - **Financial info:** Purchase history — *Collected* (App functionality, Account management). *(Card details are handled exclusively by Paystack and never collected by AMAL.)*
  - **Photos and videos:** Photos — *Collected only when user voluntarily uses Visual Search or uploads a product listing photo* (App functionality; Optional).
  - **App activity:** In-app search history — *Stored locally on device* (Personalization / recommendations).
- **Data Shared:** Only shared with payment provider (Paystack) and delivery/seller fulfillment as required to complete orders. Not sold or used for third-party advertising.

### B. App Access (for Google Play Reviewers)
- Browsing the catalog, searching products, adding to cart, and viewing product pages work **without signing in**.
- If reviewers want to test authenticated checkout / order tracking, provide a dedicated demo shopper test account (email + password) in **Play Console → App content → App access**.

### C. Ads, Content Rating & Target Audience
- **Contains Ads:** `No`
- **Target Age Group:** `13–15, 16–17, 18 and over` (do NOT select under 13; AMAL is a general shopping app).
- **Content Rating (IARC):** Select **Reference, News, or Educational / All Other App Types → Utility, Productivity, Communication, or Other** → Answer `No` to violence, sexual content, profanity, gambling, controlled substances. Users can browse/purchase physical goods (standard e-commerce). Result: **Everyone / PEGI 3**.
- **Financial Features / Government / Health / News:** `No` (standard e-commerce checkout via Paystack; no lending, banking, or crypto).
