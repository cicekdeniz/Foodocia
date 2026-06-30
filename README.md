# Foodocia: Cappadocia Gastronomy Application 🌟

Foodocia is a multi-lingual, AI-powered, and sustainability-focused cross-platform mobile application developed as a graduation project for the Department of Computer Engineering at Nevşehir Hacı Bektaş Veli University. The platform aims to completely digitalize the unique gastronomy ecosystem of Cappadocia—a UNESCO World Heritage site—and significantly enhance the culinary experiences of both domestic and international tourists.

Detailed documentation regarding the core research, design decisions, and system architecture of this project can be referenced in the verbatim file named **"denizçiçekSON.pdf"**.

## 🚀 Key Features

*   **Multi-Lingual System Architecture:** To address the region's diverse tourist demographics, the app provides full support for 6 languages (Turkish, English, Korean, Chinese, Japanese, and Spanish) across both static and dynamic content[cite: 1].
*   **AI-Powered Assistant & Personalization:** Powered by the Google Gemini 2.5 Flash API, the platform delivers[cite: 1]:
    *   Personalized restaurant recommendations based on the user's booking history and dietary preferences[cite: 1].
    *   One-sentence summaries of long user reviews pulled from the Google Places API[cite: 1].
    *   An intelligent 6-language chatbot that offers customized food and restaurant advice based on budget, location, and dietary constraints[cite: 1].
*   **"Last Chance" Sustainability Module:** Inspired by eco-friendly models to fight food waste, this module allows local businesses to list unsold surplus food items at discounted prices near closing hours[cite: 1]. It utilizes Firebase Cloud Functions to broadcast real-time notifications to users[cite: 1].
*   **Cost-Efficient Map & Navigation:** To eliminate heavy third-party API costs, the application replaces standard mapping SDKs with a custom combination of OpenStreetMap (CartoCDN Voyager theme) and the OSRM (Open Source Routing Machine) engine to draw live routes on an interactive map[cite: 1].
*   **Digital Reservation System:** A cloud-based, real-time booking infrastructure allowing users to seamlessly create, view, and cancel restaurant reservations[cite: 1].
*   **B2B Web Management Panels:** Dedicated web interfaces built for Administrators and Restaurant Owners to manage menus, operating hours, active campaigns, and surplus "Last Chance" inventories in real time[cite: 1].

## 🛠️ Tech Stack & Architecture

Foodocia is built upon a **three-tier client-server architecture** designed around the **Single Source of Truth (SSOT)** principle to maintain instantaneous synchronization between web panels and mobile clients[cite: 1].

| Layer | Technology / Tool | Architectural Purpose |
| :--- | :--- | :--- |
| **Mobile Client** | Flutter & Dart (3.x) | Cross-platform (Android & iOS) mobile user interface[cite: 1] |
| **Web Panels** | HTML5, CSS3, JavaScript | Administrative and business owner management dashboards[cite: 1] |
| **Authentication**| Firebase Authentication | Secure email/password and Google OAuth 2.0 social logins[cite: 1] |
| **Database** | Cloud Firestore | Real-time NoSQL document/collection data synchronization[cite: 1] |
| **Cloud Storage** | Firebase Storage | Secure hosting for restaurant profiles and menu imagery[cite: 1] |
| **Backend Logic** | Firebase Cloud Functions | Serverless Node.js 20 event-driven background triggers[cite: 1] |
| **Artificial Intelligence** | Google Gemini 2.5 Flash | Intelligent recommendation engine, review parsing, and chatbot[cite: 1] |
| **Localization** | Google Translate API & easy_localization | Two-tier framework translating static strings and dynamic database entries[cite: 1] |

## 📦 Key Flutter Packages Used

*   `easy_localization`: Handles JSON-based static localization[cite: 1].
*   `flutter_map` & `latlong2`: Renders customizable OpenStreetMap tiles[cite: 1].
*   `geolocator` & `geocoding`: Manages real-time GPS coordinates and reverse-geocoding[cite: 1].
*   `google_generative_ai`: Connects the application to Google's Gemini LLM infrastructure[cite: 1].
*   `cloud_firestore` & `firebase_auth`: Integrates core Firebase database and user session actions[cite: 1].

## ⚙️ System Requirements

As detailed in **"denizçiçekSON.pdf"**, the development environment requires[cite: 1]:
*   **Flutter SDK:** v3.x or higher[cite: 1]
*   **Dart SDK:** v3.x or higher[cite: 1]
*   **Android SDK:** API Level 21 (Android 5.0) or higher[cite: 1]
*   **Node.js:** v20.x (for cloud function deployments)[cite: 1]

## 🔧 Installation & Setup

1.  **Clone the Repository:**
    ```bash
    git clone [https://github.com/your_username/foodocia.git](https://github.com/your_username/foodocia.git)
    cd foodocia
    ```

2.  **Install Dependencies:**
    ```bash
    flutter pub get
    ```

3.  **Firebase Configuration:**
    *   Create a project inside the Firebase Console.
    *   Download and place `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist` into their respective native directories.
    *   Initialize the required Firestore collections (`restaurants`, `menuItems`, `reservations`, `campaigns`, `lastChance`, `notifications`, `reviews`, `users`)[cite: 1] and configure the required *Composite Indexes* through the console[cite: 1].

4.  **Run the Application:**
    ```bash
    flutter run
    ```

## 🔐 Firestore Security Rules (Sample)

The project utilizes robust role-based authorization rules to ensure data privacy[cite: 1]:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    match /restaurants/{restaurantId} {
      allow read: if request.auth != null;
      allow write: if request.auth.token.email == resource.data.ownerEmail;
    }
  }
}

