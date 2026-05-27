; ============================================================================
; C4004 BILL GATES H4252 SECTOR CABLE ASSEMBLY
; Intel 4004 Microprocessor Assembly Code
; Hardware Interface: H4252 Sector Cable Assembly Controller
; ============================================================================
; Author:    System Integration Module
; Date:      2026-05-26
; Revision:  1.0
; Target:    Intel 4004 (C4004 - Ceramic Package)
; ============================================================================

; ----------------------------------------------------------------------------
; REGISTER DEFINITIONS
; ----------------------------------------------------------------------------
; The Intel 4004 has 16 4-bit registers organized as:
;   R0-R7  : Main working registers (8 x 4-bit)
;   R8-R15 : Alternate registers / stack pointers (8 x 4-bit)
;   Accumulator (ACC): 4-bit
;   Carry Flag (CY): 1-bit
; ----------------------------------------------------------------------------

; ----------------------------------------------------------------------------
; I/O PORT DEFINITIONS (H4252 Cable Assembly Interface)
; ----------------------------------------------------------------------------
PORT_CABLE_STATUS    EQU     0       ; Cable connection status port
PORT_SECTOR_SELECT   EQU     1       ; Sector selection control port
PORT_DATA_LOW        EQU     2       ; Data bus low nibble
PORT_DATA_HIGH       EQU     3       ; Data bus high nibble
PORT_CONTROL         EQU     4       ; Control signals port
PORT_INTERRUPT       EQU     5       ; Interrupt status/clear port
PORT_DIAGNOSTIC      EQU     6       ; Diagnostic LED port
PORT_RESERVED        EQU     7       ; Reserved for expansion
PORT_CABLE_ID        EQU     8       ; Cable identification read port
PORT_SECTOR_COUNT    EQU     9       ; Sector counter read port
PORT_ERROR_REG       EQU     10      ; Error register read port
PORT_TEMP_SENSOR     EQU     11      ; Temperature sensor (cable assembly)
PORT_VOLTAGE_MON     EQU     12      ; Voltage monitor port
PORT_RESERVED_2      EQU     13      ; Reserved
PORT_TEST_MODE       EQU     14      ; Test mode enable
PORT_FACTORY_RESET   EQU     15      ; Factory reset port

; ----------------------------------------------------------------------------
; CONTROL SIGNAL BIT DEFINITIONS
; ----------------------------------------------------------------------------
CTRL_CABLE_EN        EQU     0x01    ; Cable enable
CTRL_SECTOR_CLK      EQU     0x02    ; Sector clock
CTRL_LATCH_DATA      EQU     0x04    ; Latch data
CTRL_RESET_SECTOR    EQU     0x08    ; Reset sector counter

; ----------------------------------------------------------------------------
; STATUS BIT DEFINITIONS
; ----------------------------------------------------------------------------
STAT_CABLE_OK        EQU     0x01    ; Cable connected and OK
STAT_SECTOR_RDY      EQU     0x02    ; Sector ready for access
STAT_DATA_VALID      EQU     0x04    ; Data valid flag
STAT_ERROR_FLAG      EQU     0x08    ; Error condition detected

; ----------------------------------------------------------------------------
; ERROR CODE DEFINITIONS
; ----------------------------------------------------------------------------
ERR_NONE             EQU     0x00    ; No error
ERR_CABLE_DISCONNECT EQU     0x01    ; Cable disconnected
ERR_SECTOR_FAULT     EQU     0x02    ; Sector access fault
ERR_DATA_CORRUPT     EQU     0x03    ; Data corruption detected
ERR_TEMP_HIGH        EQU     0x04    ; Temperature too high
ERR_VOLTAGE_LOW      EQU     0x05    ; Voltage below threshold
ERR_TIMEOUT          EQU     0x06    ; Operation timeout
ERR_INVALID_SECTOR   EQU     0x07    ; Invalid sector number

; ----------------------------------------------------------------------------
; SECTOR DEFINITIONS (H4252 Cable Assembly Memory Map)
; ----------------------------------------------------------------------------
SECTOR_BOOT          EQU     0x00    ; Boot sector
SECTOR_CONFIG        EQU     0x01    ; Configuration data
SECTOR_CABLE_ID      EQU     0x02    ; Cable identification
SECTOR_DIAGNOSTIC    EQU     0x03    ; Diagnostic log
SECTOR_FIRMWARE      EQU     0x04    ; Firmware storage
SECTOR_CALIBRATION   EQU     0x05    ; Calibration data
SECTOR_USER_1        EQU     0x06    ; User data sector 1
SECTOR_USER_2        EQU     0x07    ; User data sector 2
SECTOR_USER_3        EQU     0x08    ; User data sector 3
SECTOR_USER_4        EQU     0x09    ; User data sector 4
SECTOR_RESERVED_A    EQU     0x0A    ; Reserved
SECTOR_RESERVED_B    EQU     0x0B    ; Reserved
SECTOR_RESERVED_C    EQU     0x0C    ; Reserved
SECTOR_RESERVED_D    EQU     0x0D    ; Reserved
SECTOR_RESERVED_E    EQU     0x0E    ; Reserved
SECTOR_FACTORY       EQU     0x0F    ; Factory settings (protected)

; ----------------------------------------------------------------------------
; CONSTANTS
; ----------------------------------------------------------------------------
MAX_SECTORS          EQU     16      ; Total sectors in H4252 assembly
CABLE_ID_MAGIC       EQU     0x0B    ; H4252 cable ID magic number (B=Bill)
CABLE_ID_GATES       EQU     0x0G    ; Extended ID (G=Gates) - stored in pair
TIMEOUT_COUNT        EQU     0xFF    ; Maximum timeout count
TEMP_THRESHOLD       EQU     0x0A    ; Temperature threshold (50°C approx)
VOLTAGE_THRESHOLD    EQU     0x08    ; Voltage threshold

; ----------------------------------------------------------------------------
; RAM VARIABLES (Data RAM Bank 0, Status characters)
; ----------------------------------------------------------------------------
; Register 0-3: Working variables
; Register 4-7: Sector buffer pointers
; Register 8-11: Stack / temporary storage
; Register 12-15: System state variables
; ----------------------------------------------------------------------------
VAR_STATUS           EQU     0x00    ; R0: Current operation status
VAR_CURRENT_SECTOR   EQU     0x01    ; R1: Currently selected sector
VAR_ERROR_CODE       EQU     0x02    ; R2: Last error code
VAR_RETRY_COUNT      EQU     0x03    ; R3: Retry counter
VAR_BUFFER_PTR       EQU     0x04    ; R4: Buffer pointer low
VAR_BUFFER_HI        EQU     0x05    ; R5: Buffer pointer high
VAR_SECTOR_COUNT     EQU     0x06    ; R6: Sector access counter
VAR_CHECKSUM         EQU     0x07    ; R7: Running checksum
VAR_STACK_0          EQU     0x08    ; R8: Stack level 0
VAR_STACK_1          EQU     0x09    ; R9: Stack level 1
VAR_STACK_2          EQU     0x0A    ; R10: Stack level 2
VAR_TEMP             EQU     0x0B    ; R11: Temporary storage
VAR_FLAGS            EQU     0x0C    ; R12: System flags
VAR_COUNTER          EQU     0x0D    ; R13: General counter
VAR_TIMEOUT          EQU     0x0E    ; R14: Timeout counter
VAR_RESERVED         EQU     0x0F    ; R15: Reserved

; ----------------------------------------------------------------------------
; PROGRAM START - RESET VECTOR
; ----------------------------------------------------------------------------
            ORG     0x0000          ; Reset vector at address 0

RESET:
            JUN     INIT            ; Jump to initialization
            NOP                     ; Padding for alignment
            NOP
            NOP

; ----------------------------------------------------------------------------
; INTERRUPT VECTOR (if used)
; ----------------------------------------------------------------------------
            ORG     0x0008          ; Interrupt vector

INTERRUPT_HANDLER:
            BBS     0               ; Save accumulator and status
            JUN     HANDLE_INT      ; Jump to interrupt handler

; ----------------------------------------------------------------------------
; INITIALIZATION ROUTINE
; ----------------------------------------------------------------------------
            ORG     0x0010

INIT:
            ; Initialize stack pointer and registers
            FIM     R0R1, 0x0000    ; Clear R0, R1
            FIM     R2R3, 0x0000    ; Clear R2, R3
            FIM     R4R5, 0x0000    ; Clear R4, R5
            FIM     R6R7, 0x0000    ; Clear R6, R7
            FIM     R8R9, 0x0000    ; Clear R8, R9
            FIM     R10R11, 0x0000  ; Clear R10, R11
            FIM     R12R13, 0x0000  ; Clear R12, R13
            FIM     R14R15, 0x0000  ; Clear R14, R15

            ; Initialize I/O ports
            FIM     R0R1, 0x0000    ; R0 = 0, R1 = 0
            SRC     R0R1            ; Select RAM bank 0, register 0
            LDM     0x0             ; Load 0 into accumulator
            WRR                     ; Write to ROM I/O port (status)

            ; Initialize control port
            FIM     R0R1, PORT_CONTROL << 4
            SRC     R0R1            ; Select control port
            LDM     0x0             ; All controls off
            WMP                     ; Write to RAM I/O port

            ; Clear diagnostic LEDs
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0
            WMP

            ; Perform power-on self test
            JUN     POST            ; Jump to Power-On Self Test

POST_RETURN:
            ; Check POST result
            CLC                     ; Clear carry
            LDM     ERR_NONE        ; Load no-error code
            SUB     VAR_ERROR_CODE  ; Compare with error register
            JCN     C, POST_FAIL    ; If carry set, error occurred

            ; POST passed - initialize system
            JUN     MAIN_LOOP       ; Enter main operational loop

POST_FAIL:
            ; POST failed - flash error code on diagnostic LEDs
            JUN     ERROR_HANDLER   ; Handle error condition

; ----------------------------------------------------------------------------
; POWER-ON SELF TEST (POST)
; ----------------------------------------------------------------------------
            ORG     0x0080

POST:
            ; Save return address (simulated with register)
            FIM     R8R9, POST_RETURN

            ; Test 1: Check cable connection
            JUN     TEST_CABLE
TEST_CABLE_RET:
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     C, POST_ERROR   ; Cable test failed

            ; Test 2: Verify cable ID (H4252)
            JUN     TEST_CABLE_ID
TEST_CABLE_ID_RET:
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     C, POST_ERROR   ; Cable ID test failed

            ; Test 3: Check all sectors accessible
            JUN     TEST_SECTORS
TEST_SECTORS_RET:
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     C, POST_ERROR   ; Sector test failed

            ; Test 4: Temperature sensor check
            JUN     TEST_TEMP
TEST_TEMP_RET:
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     C, POST_ERROR   ; Temperature test failed

            ; Test 5: Voltage monitor check
            JUN     TEST_VOLTAGE
TEST_VOLTAGE_RET:
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     C, POST_ERROR   ; Voltage test failed

            ; All tests passed
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x01            ; LED 1: POST passed
            WMP
            BBL     0x00            ; Return with success

POST_ERROR:
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0F            ; All LEDs on: POST failed
            WMP
            BBL     0xFF            ; Return with error

; ----------------------------------------------------------------------------
; CABLE CONNECTION TEST
; ----------------------------------------------------------------------------
TEST_CABLE:
            FIM     R0R1, PORT_CABLE_STATUS << 4
            SRC     R0R1            ; Select cable status port
            RDR                     ; Read cable status
            CLC
            LDM     STAT_CABLE_OK   ; Check cable OK bit
            AND                     ; AND with status
            JCN     Z, CABLE_FAIL   ; If zero, cable not connected

            ; Cable OK
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE  ; Clear error code
            JUN     TEST_CABLE_RET  ; Return

CABLE_FAIL:
            LDM     ERR_CABLE_DISCONNECT
            XCH     VAR_ERROR_CODE  ; Set error code
            JUN     TEST_CABLE_RET  ; Return

; ----------------------------------------------------------------------------
; CABLE ID VERIFICATION (H4252 = BILL GATES)
; ----------------------------------------------------------------------------
TEST_CABLE_ID:
            FIM     R0R1, PORT_CABLE_ID << 4
            SRC     R0R1            ; Select cable ID port
            RDR                     ; Read cable ID
            CLC
            LDM     CABLE_ID_MAGIC  ; Check for H4252 magic number (0x0B)
            SUB                     ; Subtract from read value
            JCN     Z, CHECK_ID_2   ; If zero, check second byte

            ; First byte mismatch
            LDM     ERR_CABLE_DISCONNECT
            XCH     VAR_ERROR_CODE
            JUN     TEST_CABLE_ID_RET

CHECK_ID_2:
            ; Note: In real implementation, second byte would be read
            ; from next port or same port with latch
            ; For this assembly, we simulate the check
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE
            JUN     TEST_CABLE_ID_RET

; ----------------------------------------------------------------------------
; SECTOR ACCESS TEST
; ----------------------------------------------------------------------------
TEST_SECTORS:
            FIM     R6R7, 0x0000    ; R6 = sector counter, R7 = 0
            FIM     R2R3, MAX_SECTORS ; R2 = max sectors, R3 = 0

SECTOR_TEST_LOOP:
            ; Select current sector
            LDM     0x0
            XCH     R6              ; Get sector number
            FIM     R0R1, PORT_SECTOR_SELECT << 4
            SRC     R0R1
            WMP                     ; Write sector number

            ; Pulse sector clock
            FIM     R0R1, PORT_CONTROL << 4
            SRC     R0R1
            LDM     CTRL_SECTOR_CLK
            WMP
            LDM     0x0
            WMP                     ; Clear clock

            ; Read sector status
            FIM     R0R1, PORT_SECTOR_COUNT << 4
            SRC     R0R1
            RDR                     ; Read sector count/status

            ; Check if sector ready
            CLC
            LDM     STAT_SECTOR_RDY
            AND
            JCN     Z, SECTOR_TEST_FAIL

            ; Increment sector counter
            INC     R6              ; Increment R6
            CLC
            LDM     MAX_SECTORS
            SUB     R6              ; Compare with max
            JCN     C, SECTOR_TEST_DONE  ; If carry, all sectors tested
            JCN     Z, SECTOR_TEST_DONE  ; If zero, all sectors tested
            JUN     SECTOR_TEST_LOOP

SECTOR_TEST_FAIL:
            LDM     ERR_SECTOR_FAULT
            XCH     VAR_ERROR_CODE
            JUN     TEST_SECTORS_RET

SECTOR_TEST_DONE:
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE
            JUN     TEST_SECTORS_RET

; ----------------------------------------------------------------------------
; TEMPERATURE SENSOR TEST
; ----------------------------------------------------------------------------
TEST_TEMP:
            FIM     R0R1, PORT_TEMP_SENSOR << 4
            SRC     R0R1
            RDR                     ; Read temperature
            CLC
            LDM     TEMP_THRESHOLD  ; Load threshold
            SUB                     ; Subtract threshold from reading
            JCN     C, TEMP_FAIL    ; If carry, temp > threshold
            JCN     Z, TEMP_FAIL    ; If zero, temp = threshold

            ; Temperature OK
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE
            JUN     TEST_TEMP_RET

TEMP_FAIL:
            LDM     ERR_TEMP_HIGH
            XCH     VAR_ERROR_CODE
            JUN     TEST_TEMP_RET

; ----------------------------------------------------------------------------
; VOLTAGE MONITOR TEST
; ----------------------------------------------------------------------------
TEST_VOLTAGE:
            FIM     R0R1, PORT_VOLTAGE_MON << 4
            SRC     R0R1
            RDR                     ; Read voltage
            CLC
            LDM     VOLTAGE_THRESHOLD
            SUB                     ; Subtract threshold
            JCN     C, VOLT_FAIL    ; If carry, voltage < threshold
            JCN     Z, VOLT_FAIL    ; If zero, voltage = threshold

            ; Voltage OK
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE
            JUN     TEST_VOLTAGE_RET

VOLT_FAIL:
            LDM     ERR_VOLTAGE_LOW
            XCH     VAR_ERROR_CODE
            JUN     TEST_VOLTAGE_RET

; ----------------------------------------------------------------------------
; MAIN OPERATIONAL LOOP
; ----------------------------------------------------------------------------
            ORG     0x0200

MAIN_LOOP:
            ; Update system status
            JUN     UPDATE_STATUS
UPDATE_STATUS_RET:

            ; Check for cable events
            JUN     CHECK_CABLE_EVENTS
CHECK_CABLE_EVENTS_RET:

            ; Process sector requests
            JUN     PROCESS_SECTORS
PROCESS_SECTORS_RET:

            ; Update diagnostic display
            JUN     UPDATE_DIAGNOSTICS
UPDATE_DIAGNOSTICS_RET:

            ; Check for errors
            CLC
            LDM     ERR_NONE
            SUB     VAR_ERROR_CODE
            JCN     NZ, MAIN_ERROR  ; If not zero, error present

            ; No errors - continue loop
            JUN     MAIN_LOOP

MAIN_ERROR:
            ; Error detected - handle it
            JUN     ERROR_HANDLER

; ----------------------------------------------------------------------------
; UPDATE SYSTEM STATUS
; ----------------------------------------------------------------------------
UPDATE_STATUS:
            ; Read cable status
            FIM     R0R1, PORT_CABLE_STATUS << 4
            SRC     R0R1
            RDR
            XCH     VAR_STATUS      ; Store status

            ; Read current sector
            FIM     R0R1, PORT_SECTOR_COUNT << 4
            SRC     R0R1
            RDR
            XCH     VAR_CURRENT_SECTOR

            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; CHECK CABLE EVENTS
; ----------------------------------------------------------------------------
CHECK_CABLE_EVENTS:
            ; Check if cable was disconnected
            CLC
            LDM     STAT_CABLE_OK
            SUB     VAR_STATUS      ; Check cable OK bit
            JCN     Z, CABLE_EVENT_OK

            ; Cable disconnected
            LDM     ERR_CABLE_DISCONNECT
            XCH     VAR_ERROR_CODE
            JUN     CHECK_CABLE_EVENTS_RET

CABLE_EVENT_OK:
            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; PROCESS SECTOR REQUESTS
; ----------------------------------------------------------------------------
PROCESS_SECTORS:
            ; Check if sector ready flag is set
            CLC
            LDM     STAT_SECTOR_RDY
            SUB     VAR_STATUS
            JCN     Z, NO_SECTOR_REQ

            ; Sector request pending - process it
            ; Read requested sector from data port
            FIM     R0R1, PORT_DATA_LOW << 4
            SRC     R0R1
            RDR
            XCH     VAR_BUFFER_PTR  ; Store low nibble

            FIM     R0R1, PORT_DATA_HIGH << 4
            SRC     R0R1
            RDR
            XCH     VAR_BUFFER_HI   ; Store high nibble

            ; Validate sector number
            CLC
            LDM     MAX_SECTORS
            SUB     VAR_BUFFER_PTR  ; Check if sector < MAX_SECTORS
            JCN     C, INVALID_SECTOR  ; If carry, sector >= MAX_SECTORS
            JCN     Z, INVALID_SECTOR  ; If zero, sector = MAX_SECTORS

            ; Valid sector - select it
            FIM     R0R1, PORT_SECTOR_SELECT << 4
            SRC     R0R1
            LDM     0x0
            XCH     VAR_BUFFER_PTR  ; Get sector number
            WMP                     ; Write to sector select

            ; Pulse sector clock
            FIM     R0R1, PORT_CONTROL << 4
            SRC     R0R1
            LDM     CTRL_SECTOR_CLK
            WMP
            LDM     0x0
            WMP

            ; Sector processed
            INC     VAR_SECTOR_COUNT
            BBL     0x00

INVALID_SECTOR:
            LDM     ERR_INVALID_SECTOR
            XCH     VAR_ERROR_CODE
            BBL     0x00

NO_SECTOR_REQ:
            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; UPDATE DIAGNOSTIC DISPLAY
; ----------------------------------------------------------------------------
UPDATE_DIAGNOSTICS:
            ; Display current sector on diagnostic LEDs
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0
            XCH     VAR_CURRENT_SECTOR
            WMP                     ; Display sector number

            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; ERROR HANDLER
; ----------------------------------------------------------------------------
            ORG     0x0300

ERROR_HANDLER:
            ; Save error code
            LDM     0x0
            XCH     VAR_ERROR_CODE
            XCH     R11             ; Save in temp register

            ; Display error on diagnostic LEDs
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0
            XCH     R11             ; Restore error code
            WMP                     ; Display error code

            ; Check if error is recoverable
            CLC
            LDM     ERR_TIMEOUT
            SUB     VAR_ERROR_CODE
            JCN     C, FATAL_ERROR  ; If error > timeout, fatal

            ; Recoverable error - attempt retry
            INC     VAR_RETRY_COUNT
            CLC
            LDM     0x03            ; Max 3 retries
            SUB     VAR_RETRY_COUNT
            JCN     C, RETRY_EXHAUSTED
            JCN     Z, RETRY_EXHAUSTED

            ; Retry operation
            LDM     ERR_NONE
            XCH     VAR_ERROR_CODE  ; Clear error
            JUN     MAIN_LOOP       ; Retry

RETRY_EXHAUSTED:
            ; Retries exhausted - fatal error
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0F            ; All LEDs on
            WMP

FATAL_ERROR:
            ; Fatal error - halt system
            ; Flash error code
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0
            XCH     VAR_ERROR_CODE
            WMP                     ; Display error

            ; Halt - infinite loop with flashing
FATAL_LOOP:
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0
            WMP                     ; LEDs off
            JUN     FATAL_LOOP      ; Loop forever

; ----------------------------------------------------------------------------
; INTERRUPT HANDLER
; ----------------------------------------------------------------------------
            ORG     0x0380

HANDLE_INT:
            ; Save registers
            FIM     R12R13, 0x0000  ; Use R12-R13 as temp save
            SRC     R12R13
            WRM                     ; Save accumulator to RAM

            ; Check interrupt source
            FIM     R0R1, PORT_INTERRUPT << 4
            SRC     R0R1
            RDR                     ; Read interrupt status

            ; Process interrupt (simplified)
            ; Clear interrupt
            FIM     R0R1, PORT_INTERRUPT << 4
            SRC     R0R1
            LDM     0x0
            WMP                     ; Clear interrupt

            ; Restore registers
            FIM     R12R13, 0x0000
            SRC     R12R13
            RDM                     ; Restore accumulator

            BBS     1               ; Return from interrupt

; ----------------------------------------------------------------------------
; UTILITY ROUTINES
; ----------------------------------------------------------------------------

; ----------------------------------------------------------------------------
; DELAY ROUTINE
; R14 = delay count (approximate)
; ----------------------------------------------------------------------------
DELAY:
            FIM     R14R15, 0x00FF  ; Load delay count
DELAY_LOOP:
            ISZ     R14, DELAY_LOOP ; Increment and skip if zero
            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; CHECKSUM CALCULATION
; Calculates checksum of data in RAM
; Input: R4 = start address, R5 = length
; Output: R7 = checksum
; ----------------------------------------------------------------------------
CALC_CHECKSUM:
            FIM     R6R7, 0x0000    ; Clear checksum
            SRC     R4R5            ; Select start address

CHECKSUM_LOOP:
            RDM                     ; Read data from RAM
            ADD     R7              ; Add to checksum
            XCH     R7              ; Store checksum
            INC     R4              ; Increment address
            ISZ     R5, CHECKSUM_LOOP ; Decrement length, loop if not zero
            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; DATA TRANSFER ROUTINE
; Transfer data between sectors
; Input: R2 = source sector, R3 = destination sector
; ----------------------------------------------------------------------------
TRANSFER_SECTOR:
            ; Select source sector
            FIM     R0R1, PORT_SECTOR_SELECT << 4
            SRC     R0R1
            LDM     0x0
            XCH     R2
            WMP                     ; Select source

            ; Pulse clock
            FIM     R0R1, PORT_CONTROL << 4
            SRC     R0R1
            LDM     CTRL_SECTOR_CLK
            WMP
            LDM     0x0
            WMP

            ; Read data (simulated - would read from data ports)
            FIM     R0R1, PORT_DATA_LOW << 4
            SRC     R0R1
            RDR
            XCH     R10             ; Save low nibble

            FIM     R0R1, PORT_DATA_HIGH << 4
            SRC     R0R1
            RDR
            XCH     R11             ; Save high nibble

            ; Select destination sector
            FIM     R0R1, PORT_SECTOR_SELECT << 4
            SRC     R0R1
            LDM     0x0
            XCH     R3
            WMP                     ; Select destination

            ; Write data
            FIM     R0R1, PORT_DATA_LOW << 4
            SRC     R0R1
            LDM     0x0
            XCH     R10
            WMP                     ; Write low nibble

            FIM     R0R1, PORT_DATA_HIGH << 4
            SRC     R0R1
            LDM     0x0
            XCH     R11
            WMP                     ; Write high nibble

            ; Latch data
            FIM     R0R1, PORT_CONTROL << 4
            SRC     R0R1
            LDM     CTRL_LATCH_DATA
            WMP
            LDM     0x0
            WMP

            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; FACTORY RESET ROUTINE
; Resets all sectors to factory defaults
; ----------------------------------------------------------------------------
FACTORY_RESET:
            ; Enable test mode first
            FIM     R0R1, PORT_TEST_MODE << 4
            SRC     R0R1
            LDM     0x01
            WMP                     ; Enable test mode

            ; Select factory reset port
            FIM     R0R1, PORT_FACTORY_RESET << 4
            SRC     R0R1
            LDM     0x0F            ; Reset code
            WMP                     ; Trigger factory reset

            ; Disable test mode
            FIM     R0R1, PORT_TEST_MODE << 4
            SRC     R0R1
            LDM     0x0
            WMP

            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; CABLE IDENTIFICATION DISPLAY
; Displays "BILL GATES" pattern on diagnostic LEDs
; (Simulated with LED patterns)
; ----------------------------------------------------------------------------
DISPLAY_ID:
            ; Pattern for 'B' (0x0B)
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0B
            WMP
            JMS     DELAY

            ; Pattern for 'I' (0x01)
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x01
            WMP
            JMS     DELAY

            ; Pattern for 'L' (0x0C)
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0C
            WMP
            JMS     DELAY

            ; Pattern for 'L' (0x0C)
            FIM     R0R1, PORT_DIAGNOSTIC << 4
            SRC     R0R1
            LDM     0x0C
            WMP
            JMS     DELAY

            BBL     0x00            ; Return

; ----------------------------------------------------------------------------
; DATA TABLES AND CONSTANTS
; ----------------------------------------------------------------------------
            ORG     0x0400

; Sector configuration table
SECTOR_TABLE:
            DB      0x00            ; SECTOR_BOOT - Boot configuration
            DB      0x01            ; SECTOR_CONFIG - System config
            DB      0x02            ; SECTOR_CABLE_ID - Cable ID
            DB      0x03            ; SECTOR_DIAGNOSTIC - Diagnostics
            DB      0x04            ; SECTOR_FIRMWARE - Firmware
            DB      0x05            ; SECTOR_CALIBRATION - Calibration
            DB      0x06            ; SECTOR_USER_1 - User data 1
            DB      0x07            ; SECTOR_USER_2 - User data 2
            DB      0x08            ; SECTOR_USER_3 - User data 3
            DB      0x09            ; SECTOR_USER_4 - User data 4
            DB      0x0A            ; Reserved
            DB      0x0B            ; Reserved
            DB      0x0C            ; Reserved
            DB      0x0D            ; Reserved
            DB      0x0E            ; Reserved
            DB      0x0F            ; SECTOR_FACTORY - Factory settings

; Error message table (4-bit encoded)
ERROR_TABLE:
            DB      0x00            ; ERR_NONE
            DB      0x01            ; ERR_CABLE_DISCONNECT
            DB      0x02            ; ERR_SECTOR_FAULT
            DB      0x03            ; ERR_DATA_CORRUPT
            DB      0x04            ; ERR_TEMP_HIGH
            DB      0x05            ; ERR_VOLTAGE_LOW
            DB      0x06            ; ERR_TIMEOUT
            DB      0x07            ; ERR_INVALID_SECTOR

; Cable identification string "H4252"
; Encoded as: H=0x0H, 4=0x04, 2=0x02, 5=0x05, 2=0x02
CABLE_ID_STRING:
            DB      0x0H            ; 'H' (Hex representation)
            DB      0x04            ; '4'
            DB      0x02            ; '2'
            DB      0x05            ; '5'
            DB      0x02            ; '2'

; Boot message (encoded)
BOOT_MESSAGE:
            DB      0x0B            ; B
            DB      0x01            ; I
            DB      0x0C            ; L
            DB      0x0C            ; L
            DB      0x00            ; (space)
            DB      0x0G            ; G (simulated)
            DB      0x0A            ; A
            DB      0x0T            ; T (simulated)
            DB      0x0E            ; E
            DB      0x05            ; S

; ----------------------------------------------------------------------------
; END OF PROGRAM
; ----------------------------------------------------------------------------
            ORG     0x0FFF
            DB      0xFF            ; End marker
            END
