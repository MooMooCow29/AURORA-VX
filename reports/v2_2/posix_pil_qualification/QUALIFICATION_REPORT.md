# **<u>AURORA-VX v2.2 POSIX PIL-surrogate qualification</u>**

- Samples: **5000**
- Maximum absolute residual: **0.825589**
- Maximum relative residual: **825589**
- Per-channel float32 tolerances: **PASS**
- Controller execution P99: **1.172 us**
- Host round-trip P99: **310.146 us**
- Protocol/fault tests passed: **9/9**
- Overall: **PASS**

## **<u>Claim boundary</u>**

This executes independently compiled C in a separate POSIX process through the
same binary framing intended for a physical controller. It validates generated-
interface behaviour, protocol resilience and timing instrumentation, but it is
**not** evidence from an STM32 processor and must not be called microcontroller
PIL or physical HIL.
