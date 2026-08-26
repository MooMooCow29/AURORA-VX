# **<u>Recruiter Demonstration Guide</u>**

*The goal is to demonstrate engineering judgement and evidence, not to show every file.*

## **<u>Ten-Minute Demonstration</u>**

### **<u>Minute 0-1: Define the problem</u>**

Explain that AURORA-VX is a synthetic civilian eVTOL digital twin used to demonstrate the path from system requirements to embedded-controller evidence.

### **<u>Minute 1-3: Show the architecture</u>**

Open `docs/assets/system_architecture.svg`. Explain truth-estimate-command separation and why the candidate ESKF remains isolated.

### **<u>Minute 3-5: Run the combined mission</u>**

```matlab
AURORA_VX_startup
app = run_vx_console;
```

Run the combined scenario. Highlight GNSS denial, rotor degradation, fault confirmation, reduced envelope, diversion and landing.

### **<u>Minute 5-7: Show embedded assurance</u>**

Open the POSIX qualification report and explain that the controller runs as independently compiled float32 C through the final CRC-protected transport.

### **<u>Minute 7-8: Show traceability</u>**

Open `requirements/requirements_v2.csv` and `requirements/verification_map.csv`. Select one requirement and follow it to the test source and expected evidence.

### **<u>Minute 8-9: Explain limitations</u>**

State clearly that physical STM32 PIL and closed-loop physical HIL remain planned. Explain why host timing is not target WCET.

### **<u>Minute 9-10: Discuss next work</u>**

Describe the planned STM32 integration, measured memory/timing evidence and physical HIL promotion.

## **<u>Strong Discussion Points</u>**

- Why truth must not enter control.
- Why a sophisticated ESKF was placed in shadow mode rather than trusted prematurely.
- Why protocol sequence numbers and ticks are both needed.
- Why absolute tolerances are necessary near zero outputs.
- Why structural coverage does not prove correctness.
- Why physical hardware evidence is a separate release level.

## **<u>Claims to Avoid</u>**

Do not say that the project is flight-ready, certified, industrially approved, physically validated or based on employer data.
