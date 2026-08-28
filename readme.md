<div align="center">

# 🌿 GWEN
### AI-Powered Personal Health & Disaster Resilience Companion

[![SIH 2026](https://img.shields.io/badge/SIH_2026-PS_26181-blue?style=for-the-badge)](https://sih.gov.in)
[![Sponsor](https://img.shields.io/badge/Sponsor-Qualcomm_Inc.-red?style=for-the-badge)](https://qualcomm.com)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter)](https://flutter.dev)
[![ESP32](https://img.shields.io/badge/ESP32-Firmware-E7352C?style=for-the-badge)](https://espressif.com)
[![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

> Gwen watches your vitals and your environment, learns what's normal for YOU,  
> and warns you before a health risk becomes an emergency —  
> with no internet, no cellular signal, speaking your language.

</div>

---

## 📌 Table of Contents

- [What is Gwen?](#-what-is-gwen)
- [The Three Parts](#-the-three-parts)
- [Team](#-team)
- [Repo Structure](#-repo-structure)
- [Branch Strategy](#-branch-strategy)
- [Team Contracts](#-team-contracts-read-this-before-coding)
- [Setup Instructions](#-setup-instructions)
- [Integration Map](#-integration-map)
- [Workflow Rules](#-workflow-rules)
- [Tech Stack](#-tech-stack)
- [Honest Limitations](#-honest-limitations)
- [Roadmap](#-roadmap)

---

## 🌿 What is Gwen?

Gwen is a **health-safety companion** made of three parts working together:

| Part | What it is |
|---|---|
| 📱 **Mobile App** | The brain — processes vitals, runs the AI risk engine, voice assistant |
| ⌚ **Smartwatch** | Galaxy Watch 4 — continuous HR, SpO2, activity, sleep via Health Connect |
| 🔵 **The Puck** | A standalone physical device — environment sensors, LoRa radio, Meshtastic mesh |

**What Gwen is NOT:** a diagnostic medical device.  
Gwen indicates risk and gives practical guidance. It never diagnoses a condition.  
This is stated explicitly in the app and in every pitch.

---

## 🔩 The Three Parts

### Part A — Mobile App
- Two-stage AI risk engine (Isolation Forest → Random Forest)
- Personalized baseline that learns what's normal *for you*
- Offline-first: all AI inference runs on-device via TFLite
- Voice assistant: Qwen 3 (offline, default) + Grok (online, opt-in)
- SOS: SMS → queue → Meshtastic fallback
- 12 screens, multilingual, works with zero internet

### Part B — The Puck
- ESP32 (C3/S3) + LoRa radio (Meshtastic firmware)
- Sensors: DHT22, MQ-135, BMP280, MPU6050, MAX30102, MLX90614
- OLED display + LED ring + speaker + vibration motor
- Solar panel + 2000–3000mAh LiPo — ~12–20h runtime
- FM broadcast receiver (inbound emergency alerts only)
- Peer-to-peer mesh communication with zero infrastructure

### Part C — AI Risk Engine
