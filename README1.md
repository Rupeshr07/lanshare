# Folder Live Server 📁🚀

app name : FileBeacon 📁🚀

A powerful, secure, and easy-to-use Flutter desktop application that allows you to instantly host and share local folders over your local network (LAN) via HTTP.

Turns your computer into a local file server in seconds, complete with a beautiful web interface for clients and PIN-based security.

## ✨ Key Features

- **⚡ Instant Hosting**: simply select a directory and click "Go Live" to start serving files.
- **🔒 Secure Access**: Automatically generates a 6-digit PIN. Clients must enter this PIN to access the files, ensuring your data is protected from unauthorized access on the network.
- **🌐 Beautiful Web Interface**: Clients access your files through a modern, responsive web browser interface. No app installation required on the client side!
  - Responsive design (works on mobile and desktop).
  - Breadcrumb navigation.
  - File icons and size indicators.
  - Dark/Light mode optimized UI (based on system/CSS).
- **📡 LAN Sharing**: Toggle "Share on LAN" to make your server accessible to any device on your Wi-Fi network (phones, tablets, other laptops).
- **👀 Device Discovery**: Integrated presence service allows instances of Folder Server to discover each other on the network.
- **⚙️ Configurable**:
  - Custom Port selection (default: 8080).
  - Custom Device Name.
  - Discovery Server URL configuration.

## 🛠️ Technology Stack

This project is built with **Flutter** for the desktop UI and uses **Dart** for the backend server logic running within the app.

- **UI Framework**: [Flutter](https://flutter.dev) (Windows/Linux/macOS)
- **Server Core**: [`shelf`](https://pub.dev/packages/shelf) & [`shelf_router`](https://pub.dev/packages/shelf_router) - Handling HTTP requests and routing.
- **Static Serving**: [`shelf_static`](https://pub.dev/packages/shelf_static) - Serving file content.
- **Networking**: Native `dart:io` for socket handling and IP discovery.

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed on your machine.
- A desktop environment (Windows, macOS, or Linux). _Note: This project is optimized for Windows._

### Installation & Run

1.  **Clone the repository**:

    ```bash
    git clone https://github.com/yourusername/folder_server.git
    cd folder_server
    ```

2.  **Install dependencies**:

    ```bash
    flutter pub get
    ```

3.  **Run the application**:
    ```bash
    # For Windows
    flutter run -d windows
    ```

## 📖 Usage Guide

1.  **Select a Folder**: Click the "Select Folder" button to choose the directory you want to share.
2.  **Configure (Optional)**:
    - Change the **Device Name** to identify yourself to others.
    - Set a specific **Port** if needed.
    - Enable **Share on LAN** to allow external devices to connect.
    - Enable **Device Discovery** if using a presence server.
3.  **Go Live**: Click the **Go Live** button.
4.  **Share Credentials**:
    - The app will display a **URL** (e.g., `http://192.168.1.5:8080`) and a **PIN**.
    - Share this URL and PIN with anyone you want to give access to.
5.  **Client Access**:
    - The user opens the URL in their web browser.
    - Enters the PIN.
    - Browses and downloads files!

## 🛡️ Security Note

- **PIN Protection**: While the app uses a PIN, it is transmitted over HTTP (unless you configure a reverse proxy with SSL). This is designed for trusted local networks (Home/Office Wi-Fi).
- **Firewall**: On Windows, the first time you run "Share on LAN", the Windows Firewall may ask for permission. You must allow access for outside devices to connect.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1.  Fork the project.
2.  Create your feature branch (`git checkout -b feature/AmazingFeature`).
3.  Commit your changes (`git commit -m 'Add some AmazingFeature'`).
4.  Push to the branch (`git push origin feature/AmazingFeature`).
5.  Open a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
