# 水下影像增強系統 (Underwater Image Enhancement System)

本專案旨在解決水下影像因光線在水中散射、吸收不均所造成的色彩失真問題。我們採用經典的 Gray World 理論設計色彩校正演算法，並以軟硬體協同設計 (Hardware/Software Co-design) 的方式實現此系統。

## 系統架構

本系統以 Xilinx PYNQ-Z2 FPGA 開發板為核心，整合了硬體加速與軟體控制的優勢。

- **硬體 (Hardware):**
  使用 Verilog HDL 設計並實作專為色彩校正演算法打造的硬體 IP (Intellectual Property)。此 IP 部署於 PYNQ-Z2 的 FPGA 邏輯單元中，負責高速的影像像素運算。

- **軟體 (Software):**
  利用 Python 語言及 PYNQ (Python on ZYNQ) 框架，在開發板的 ARM 處理器上運行。軟體層主要負責：
  - 系統控制訊號的發送。
  - 影像資料的記憶體搬運 (Memory Operation)。
  - 透過 HDMI 將處理後的影像輸出至螢幕。

![電路架構](README_SRC/電路架構.png)

## 個人貢獻

在此專題中，我主要負責以下幾個部分：
1.  **硬體 IP 開發:** 根據 Gray World 演算法，使用 Verilog 設計核心影像處理 IP。
2.  **IP Testbench 編寫:** 建立測試平台 (Test Fixture) 來驗證硬體 IP 的邏輯功能與正確性。
3.  **軟體整合:** 設計並編寫 Python 程式，實現影像資料在處理器與 FPGA 之間的傳輸，並發送控制訊號以驅動硬體 IP。

## 檔案說明

由於完整的 Vivado 專案結構過於龐大且複雜，本儲存庫僅包含核心的設計與控制程式碼。

- `src/Image_Processor.v`: 實現色彩校正演算法的核心硬體 IP 模組。
- `src/IP_tb.v`: 用於模擬與驗證 `Image_Processor.v` 功能的 Testbench。
- `src/Underwater_Image_Restoration.ipynb`: 在 PYNQ-Z2 開發板上執行的 Jupyter Notebook，用於控制整個影像處理流程。

## 專案海報

![專案海報](README_SRC/專題海報.jpg)

