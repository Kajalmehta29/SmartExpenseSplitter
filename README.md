# Smart Expense Splitter 💰

A Full Stack mobile application for splitting expenses, featuring **JWT Authentication**, **Group Management**, and a **Debt Simplification Algorithm**.

## 📂 Project Structure
* **`/backend`**: Java Spring Boot API (Logic, Security, Database).
* **`/frontend`**: Flutter Mobile App (UI, State Management).

## 🚀 Key Features
* **Multi-Group Support:** Manage specific groups (e.g., "Goa Trip", "Rent").
* **Smart Algorithms:** Reduces circular debt (Alice -> Bob -> Charlie -> Alice).
* **Secure:** Role-based access with JWT Tokens.
* **Flexible Splits:** Supports Equal and Exact Amount splitting.

## 🛠️ How to Run

### 1. Backend (Java)
```bash
cd backend
# Update application.properties with your MySQL credentials
./mvnw spring-boot:run

cd frontend
flutter pub get
flutter run