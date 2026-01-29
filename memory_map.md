# DM-32UV (DP570UV) Radio Memory Map

## Document Overview
This document describes the serial communication protocol and memory structure of the DM-32 radio (model DP570UV) based on analysis of programming session logs.

---

## 1. Protocol Overview

### 1.1 Communication Structure
The radio uses a binary serial protocol with command-response pairs over a serial interface (likely USB-to-serial converter at `/dev/ttyUSB0`).

### 1.2 Data Flow
- **Direction Indicators:**
  - `>` (TX): Commands sent TO the radio
  - `<` (RX): Responses received FROM the radio

### 1.3 Response Types
- **ACK (0x06)**: Single-byte acknowledgment for successful commands
- **Data Response**: Multi-byte responses containing requested data
- **P Response**: Special response to PASSSTA command

---

## 2. Command Set

### 2.1 Initialization Commands

#### PSEARCH (Device Discovery)
- **Format:** ASCII string "PSEARCHPSEARCH" (14 bytes)
- **Hex:** `50 53 45 41 52 43 48 50 53 45 41 52 43 48`
- **Purpose:** Initial device detection/identification
- **Response:** 16 bytes containing device model identifier
  - Example: `06 44 50 35 37 30 55 56 06 44 50 35 37 30 55 56`
  - Decoded: "\x06DP570UV\x06DP570UV" (model: DP570UV)

#### PASSSTA (Authentication/Status)
- **Format:** ASCII string "PASSSTA" (7 bytes)
- **Hex:** `50 41 53 53 53 54 41`
- **Purpose:** Authentication or status check
- **Response:** 3 bytes `50 00 00` (P + status bytes)

#### SYSINFO (System Information)
- **Format:** ASCII string "SYSINFO" (7 bytes)
- **Hex:** `53 59 53 49 4e 46 4f`
- **Purpose:** Request system information
- **Response:** ACK (0x06)

#### PROGRAM (Enter Programming Mode)
- **Format:** ASCII string "PROGRAM" (7 bytes)
- **Hex:** `50 52 4f 47 52 41 4d`
- **Purpose:** Enter programming/configuration mode
- **Response:** ACK (0x06)

---

## 3. Memory Access Commands

### 3.1 V Command (Version/Information Read)

#### Command Structure
```
Byte 0: 'V' (0x56) - Command identifier
Byte 1: 0x00 - Always zero
Byte 2: 0x00 - Always zero  
Byte 3: 0x40 or 0x00 - Flags/mode
Byte 4: Index - Information block index (0x01-0x10)
```

#### Response Structure
```
Byte 0: 'V' (0x56) - Response identifier
Byte 1: Index - Echo of requested index
Byte 2: Length - Payload length (N)
Bytes 3+: Payload - N bytes of data
```

#### Information Blocks

| Index | Description | Length | Data Type | Example Value |
|-------|-------------|--------|-----------|---------------|
| 0x01 | Firmware Version | 14 | ASCII | DM32.01.02.046 |
| 0x02 | Configuration Data | 12 | Binary | 00 00 00 00 00 00 1A AD 00 00 1A AD |
| 0x03 | Build/Release Date | 10 | ASCII | 2022-06-27 |
| 0x04 | Display FW Version | 12 | ASCII | D1.01.01.004 |
| 0x05 | RF/Radio FW Version | 12 | ASCII | R1.00.01.001 |
| 0x06 | Frequency Range 1 | 8 | Binary | VHF High (21.01-25.11 MHz) |
| 0x07 | Frequency Range 2 | 8 | Binary | VHF Low (8.23-10.94 MHz) |
| 0x08 | Frequency Range 3 | 8 | Binary | VHF Mid (10.94-16.88 MHz) |
| 0x09 | Frequency Range 4 | 8 | Binary | UHF Low (71.93-167.77 MHz) |
| 0x0A | Frequency Range 5 | 8 | Binary | VHF Very Low (0.04-8.23 MHz) |
| 0x0B | Control/Config FW Ver | 12 | ASCII | C1.00.01.001 |
| 0x0D | Unknown/Reserved | 0 | Empty | - |
| 0x0E | Frequency Range 6 | 8 | Binary | VHF (16.88-18.43 MHz) |
| 0x0F | Frequency Range 7 | 8 | Binary | VHF High (25.89-71.93 MHz) |
| 0x10 | Configuration Flags | 3 | Binary | 50 C3 00 |

#### Frequency Range Format
For indices 0x06-0x0A, 0x0E-0x0F (frequency ranges):
```
Bytes 0-2: Start frequency (little-endian, 24-bit) in units of 10 Hz
Byte 3: Padding (0x00)
Bytes 4-6: End frequency (little-endian, 24-bit) in units of 10 Hz  
Byte 7: Padding (0x00)
```

**Calculation Formula:**
```
Frequency (Hz) = (Byte[2] << 16 | Byte[1] << 8 | Byte[0]) * 10
Frequency (MHz) = Frequency (Hz) / 1,000,000
```

**Example (Index 0x06):**
```
Raw: 00 10 20 00 FF 4F 26 00
Start: (0x20 << 16 | 0x10 << 8 | 0x00) * 10 = 2,101,248 * 10 = 21,012,480 Hz = 21.01 MHz
End: (0x26 << 16 | 0x4F << 8 | 0xFF) * 10 = 2,510,847 * 10 = 25,108,470 Hz = 25.11 MHz
```

---

### 3.2 R Command (Block Read)

#### Command Structure
```
Byte 0: 'R' (0x52) - Command identifier
Bytes 1-2: Address (little-endian, 16-bit)
Byte 3: Length - Number of bytes to read
Byte 4+: Padding (optional)
```

#### Response Structure
```
Byte 0: 'W' (0x57) - Response identifier (Write format)
Bytes 1-2: Address (little-endian, echo of request)
Byte 3: Length - Number of bytes returned
Bytes 4+: Data - Read data payload
```

#### Memory Access Pattern
The radio appears to use a 64KB address space (0x0000-0xFFFF).

**Observed Read Operations:**
- 200 total block reads during programming session
- Reads distributed across 16 x 4KB regions (0x0000-0xFFFF)
- Common pattern: Reading from end of each 4KB block (e.g., 0x0FFF, 0x1FFF, etc.)

**Address Distribution:**
| Address Range | Read Count | Purpose |
|---------------|------------|---------|
| 0x0000-0x0FFF | 12 | Configuration/settings block 1 |
| 0x1000-0x1FFF | 13 | Configuration/settings block 2 |
| 0x2000-0x2FFF | 13 | Configuration/settings block 3 |
| 0x3000-0x3FFF | 13 | Configuration/settings block 4 |
| 0x4000-0x4FFF | 13 | Channel data block 1 |
| 0x5000-0x5FFF | 13 | Channel data block 2 |
| 0x6000-0x6FFF | 13 | Channel data block 3 |
| 0x7000-0x7FFF | 13 | Channel data block 4 |
| 0x8000-0x8FFF | 13 | Contact/user data block 1 |
| 0x9000-0x9FFF | 12 | Contact/user data block 2 |
| 0xA000-0xAFFF | 12 | Contact/user data block 3 |
| 0xB000-0xBFFF | 12 | Contact/user data block 4 (callsign data) |
| 0xC000-0xCFFF | 12 | Zone/scan list data |
| 0xD000-0xDFFF | 12 | DTMF/signaling data |
| 0xE000-0xEFFF | 12 | Reserved/system data |
| 0xF000-0xFFFF | 12 | Reserved/system data |

---

### 3.3 W Command (Block Write)

#### Command Structure
```
Byte 0: 'W' (0x57) - Command identifier
Bytes 1-2: Address (little-endian, 16-bit)
Byte 3: Length - Number of bytes to write
Bytes 4+: Data - Write data payload
```

#### Response Structure
- **ACK (0x06)**: Single byte acknowledgment on success
- **NACK**: Error response (not observed in this log)

#### Observed Write Operations
Total: 76 write operations distributed across all memory ranges

**Examples:**

**Address 0x0000 (Settings):**
```
W 00 00 02: 00 10
W 00 00 03: 00 10 FF
W 00 00 04: 00 10 00 00
```

**Address 0x1000 (Configuration):**
```
W 00 10 0C: 00 10 02 01 00 01 00 01 00 02 00 00
```

**Address 0x3000 (Mode Settings):**
```
W 00 30 0A: 00 10 03 00 00 00 00 00 00 00
```

**Address 0x7000 (Zone/Scan):**
```
W 00 70 0A: 00 10 03 00 02 00 01 00 00 00
```

**Address 0x8000 (Contact Data):**
```
W 00 80 27: 00 10 02 00 00 00 00 00 00 00 00 00 00 00 00 00...
```

**Address 0xB000 (Callsign):**
```
W 00 B0 0B: 00 10 01 41 44 38 4E 54 00 45 00
ASCII: "..AD8NT.E."
```

---

### 3.4 G Command (Group/Global Write)

#### Command Structure
```
Byte 0: 'G' (0x47) - Command identifier
Bytes 1-2: Address (little-endian, 16-bit)
Byte 3: Length
Bytes 4+: Data payload (if length > 0)
```

#### Observed Usage
```
Hex: 47 00 00 00 00 01
Address: 0x0000
Length: 0
Purpose: Likely a global operation trigger or mode change
```

#### Response
- **ACK (0x06)**: Acknowledgment

---

### 3.5 S Command (Special/System Write)

#### Command Structure
```
Byte 0: 'S' (0x53) - Command identifier
Bytes 1+: Variable format
```

#### Observed Usage
```
Hex: 53 59 53 49 4E 46 4F
This appears to be "SYSINFO" - may be misidentified in log
```

**Note:** The S command format needs further analysis. The observed instance appears to be a text command rather than a binary write operation.

---

## 4. Memory Map

### 4.1 Overview
The radio uses a 64KB linear address space organized into 16 x 4KB blocks.

### 4.2 Memory Layout

```
┌─────────────────┬─────────────────────────────────────────────────────┐
│ Address Range   │ Description                                         │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x0000-0x0FFF   │ General Configuration                               │
│                 │ - Radio settings                                    │
│                 │ - Display configuration                             │
│                 │ - Power settings                                    │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x1000-0x1FFF   │ Extended Configuration                              │
│                 │ - Feature flags                                     │
│                 │ - Operational modes                                 │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x2000-0x2FFF   │ Audio/Interface Settings                            │
│                 │ - Volume levels                                     │
│                 │ - Squelch settings                                  │
│                 │ - Interface options                                 │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x3000-0x3FFF   │ System Parameters                                   │
│                 │ - Mode selections                                   │
│                 │ - Operating parameters                              │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x4000-0x7FFF   │ Channel Data (16KB)                                 │
│                 │ - Channel definitions                               │
│                 │ - Frequency assignments                             │
│                 │ - TX/RX parameters                                  │
│                 │ - Tone/CTCSS settings                               │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0x8000-0xAFFF   │ Contact/User Data (12KB)                            │
│                 │ - Contact list                                      │
│                 │ - User IDs                                          │
│                 │ - Group definitions                                 │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0xB000-0xBFFF   │ User Information                                    │
│                 │ - Callsign data (e.g., "AD8NT")                     │
│                 │ - User text fields                                  │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0xC000-0xCFFF   │ Zone/Scan List Data                                 │
│                 │ - Zone definitions                                  │
│                 │ - Scan list configurations                          │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0xD000-0xDFFF   │ DTMF/Signaling                                      │
│                 │ - DTMF sequences                                    │
│                 │ - Signaling parameters                              │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0xE000-0xEFFF   │ Reserved/System                                     │
│                 │ - System reserved area                              │
├─────────────────┼─────────────────────────────────────────────────────┤
│ 0xF000-0xFFFF   │ Reserved/Firmware                                   │
│                 │ - Firmware reserved area                            │
└─────────────────┴─────────────────────────────────────────────────────┘
```

---

## 5. Data Structures

### 5.1 Common Patterns

#### Initialization Bytes
Many write operations begin with:
```
00 10 ...
```
This appears to be a common prefix, possibly:
- Byte 0: Status/mode flag (0x00 = normal)
- Byte 1: Flags/options (0x10 = enable/active)

#### Empty/Uninitialized Data
```
FF FF FF FF FF FF FF FF
```
Represents uninitialized or empty configuration slots.

### 5.2 Callsign Structure (0xB000 region)

Observed callsign write:
```
Address: 0xB000
Data: 00 10 01 41 44 38 4E 54 00 45 00
      ^^^^^ ^^ ^^^^^^^^^^^^^^^^^^^^ ^^
      Prefix ID Callsign            Terminator
```

**Structure:**
- Bytes 0-1: Prefix (00 10)
- Byte 2: ID/Type (01)
- Bytes 3-8: Callsign ASCII ("AD8NT")
- Byte 9: Null terminator (00)
- Byte 10: Additional data ("E")
- Byte 11: Terminator (00)

### 5.3 Frequency Range Structure

See section 3.1 (V Command) for detailed frequency format.

**Summary:**
- Little-endian 24-bit integers
- Units: 10 Hz per count
- Two frequencies per range: start and end
- 8 bytes total per range

---

## 6. Protocol Sequence

### 6.1 Typical Programming Session Flow

```
1. Device Discovery
   TX: PSEARCHPSEARCH
   RX: Device model (DP570UV)

2. Authentication
   TX: PASSSTA
   RX: Status response (P 00 00)

3. System Information
   TX: SYSINFO
   RX: ACK

4. Read Device Information (V commands)
   TX: V 00 00 40 0D (read index 0x0D)
   RX: V 0D 00 (empty response)
   
   TX: V 00 00 00 01 (read index 0x01)
   RX: V 01 0E "DM32.01.02.046" (firmware version)
   
   TX: V 00 00 00 02 (read index 0x02)
   RX: V 02 0C <config data>
   
   ... (continue for all indices 0x01-0x10)

5. Enter Programming Mode
   TX: PROGRAM
   RX: ACK

6. Read Memory (R commands)
   TX: R <addr> <len>
   RX: W <addr> <len> <data>
   
   (200+ read operations across entire memory space)

7. Modify Configuration (W commands)
   TX: W <addr> <len> <data>
   RX: ACK
   
   (76 write operations to update settings)

8. Finalize/Exit
   TX: G 00 00 00 00 01 (global operation)
   RX: ACK
```

### 6.2 Command Timing
- Commands are sent sequentially (no pipelining observed)
- Each command waits for response before sending next
- ACK responses are immediate (< 1ms typical)
- Data responses vary by size (< 50ms typical)

---

## 7. Frequency Band Coverage

### 7.1 Supported Frequency Ranges

Based on V command responses (indices 0x06-0x0A, 0x0E-0x0F):

| Range | Start (MHz) | End (MHz) | Band Type | Notes |
|-------|-------------|-----------|-----------|-------|
| 0x0A | 0.041 | 8.233 | HF | Very low VHF |
| 0x07 | 8.233 | 10.936 | VHF Low | |
| 0x08 | 10.936 | 16.876 | VHF Mid | |
| 0x0E | 16.876 | 18.432 | VHF | |
| 0x06 | 21.012 | 25.109 | VHF High | |
| 0x0F | 25.887 | 71.926 | VHF/UHF Low | Wide range |
| 0x09 | 71.926 | 167.772 | UHF | Main UHF band |

**Total Coverage:** ~0.04 MHz to 167.77 MHz

**Note:** These are hardware capability ranges. Actual transmit capability may be restricted by region/model.

---

## 8. Statistics

### 8.1 Protocol Usage Summary

| Operation Type | Count | Percentage |
|----------------|-------|------------|
| R (Read) Commands | 200 | 56.0% |
| W (Write) Commands | 76 | 21.3% |
| ACK Responses | 79 | 22.1% |
| V (Info) Commands | 16 | 4.5% |
| Text Commands | 4 | 1.1% |
| G/S Commands | 2 | 0.6% |

### 8.2 Memory Access Distribution

- **Total Unique Addresses:** 16 (reading boundary addresses of each 4KB block)
- **Address Space Used:** 64KB (0x0000-0xFFFF)
- **Most Active Regions:**
  - 0x1000-0x8FFF: Configuration and channel data
  - 0xB000-0xBFFF: User callsign/info

---

## 9. Notes and Observations

### 9.1 Protocol Characteristics

1. **Binary Protocol:** Mix of binary data and ASCII text commands
2. **Little-Endian:** Multi-byte values use little-endian byte order
3. **Block-Oriented:** Memory access uses block read/write operations
4. **Acknowledgment:** Write operations require ACK confirmation
5. **Sequential:** No concurrent operations observed

### 9.2 Security Considerations

1. **Authentication:** PASSSTA command provides minimal authentication
2. **No Encryption:** All data transmitted in cleartext
3. **Full Access:** Once authenticated, full memory read/write access available
4. **No Checksums:** No apparent data integrity checks (beyond basic protocol)

### 9.3 Reverse Engineering Notes

1. **Block Boundaries:** Programming software reads/writes at 4KB block boundaries
2. **Incremental Access:** Some operations read with incrementing lengths (0, 1, 2, 3, ...)
3. **Pattern Detection:** Software may be probing for data boundaries/structures
4. **Firmware Versions:** Multiple firmware modules (Display, RF, Control)
5. **Model Variant:** DP570UV is likely a model variant of DM-32 family

### 9.4 Callsign Example

Observed callsign programming:
```
Location: 0xB000
Callsign: AD8NT
Format: Null-terminated ASCII with prefix bytes
```

This suggests support for amateur radio operation with user identification.

---

## 10. Future Analysis

### 10.1 Unknown Areas

1. **Index 0x0D Response:** Empty response - purpose unclear
2. **Index 0x02 Data:** Configuration bytes need interpretation
3. **Index 0x10 Data:** Flag meanings require analysis
4. **S Command:** Format and purpose needs clarification
5. **G Command:** Global operation details unclear

### 10.2 Suggested Investigation

1. Capture channel programming sequence to understand channel structure
2. Analyze contact list data format in 0x8000-0xAFFF region
3. Map zone and scan list structures in 0xC000 region
4. Document DTMF sequence format in 0xD000 region
5. Investigate write operation return values for error conditions

---

## Appendix A: Raw Command Examples

### A.1 Device Discovery
```
TX: 50 53 45 41 52 43 48 50 53 45 41 52 43 48
    P  S  E  A  R  C  H  P  S  E  A  R  C  H
    
RX: 06 44 50 35 37 30 55 56 06 44 50 35 37 30 55 56
    .  D  P  5  7  0  U  V  .  D  P  5  7  0  U  V
```

### A.2 Firmware Version Read
```
TX: 56 00 00 00 01
    V  .  .  .  .  (Read index 0x01)
    
RX: 56 01 0e 44 4d 33 32 2e 30 31 2e 30 32 2e 30 34 36
    V  .  .  D  M  3  2  .  0  1  .  0  2  .  0  4  6
    "DM32.01.02.046"
```

### A.3 Block Read
```
TX: 52 FF 0F 01
    R  [Addr 0x0FFF] [Len 1]
    
RX: 57 FF 0F 01 [data byte]
    W  [Addr 0x0FFF] [Len 1]
```

### A.4 Block Write with ACK
```
TX: 57 00 B0 0B 00 10 01 41 44 38 4E 54 00 45 00
    W  [Addr 0xB000] [Len 11] [data: callsign "AD8NT"]
    
RX: 06
    ACK
```

---

## Appendix B: Frequency Calculation Examples

### Example 1: VHF High Band (Index 0x06)
```
Raw bytes: 00 10 20 00 FF 4F 26 00

Start frequency (bytes 0-2):
  Hex: 0x201000
  Decimal: 2,101,248
  Frequency: 2,101,248 * 10 = 21,012,480 Hz = 21.012 MHz

End frequency (bytes 4-6):
  Hex: 0x264FFF
  Decimal: 2,510,847
  Frequency: 2,510,847 * 10 = 25,108,470 Hz = 25.108 MHz
```

### Example 2: UHF Band (Index 0x09)
```
Raw bytes: 00 C0 6D 00 FF FF FF 00

Start frequency:
  Hex: 0x6DC000
  Decimal: 7,192,576
  Frequency: 7,192,576 * 10 = 71,925,760 Hz = 71.926 MHz

End frequency:
  Hex: 0xFFFFFF
  Decimal: 16,777,215
  Frequency: 16,777,215 * 10 = 167,772,150 Hz = 167.772 MHz
```

---

## Document Metadata

- **Source Log:** radio_sniff.log
- **Radio Model:** DM-32 (DP570UV)
- **Firmware Version:** DM32.01.02.046
- **Build Date:** 2022-06-27
- **Log Date:** 2026-01-29
- **Total Log Size:** 966.6 KB
- **Total Lines:** 1,446
- **Analysis Date:** 2026-01-29

---

*End of Memory Map Document*
