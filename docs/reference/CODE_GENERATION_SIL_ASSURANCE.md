# **<u>Code-generation and SIL assurance</u>**

## **<u>Code-generation gate</u>**

The v2.1 gate configures both the native avionics model and the Stateflow
supervisor for the ERT system target and generated-code-only builds.

Evidence includes:

- component name;
- source model;
- build duration;
- newly generated C files;
- newly generated header files;
- generated-byte total;
- generated artifact paths;
- declaration that no manual source edit was required.

## **<u>SIL gate</u>**

The native avionics harness executes the same qualification input in:

1. Normal Model-block mode;
2. Model-reference Software-in-the-loop mode.

The gate checks both:

```text
maximum absolute error <= 1e-9
maximum relative error <= 1e-8
```

Both conditions must pass.

## **<u>What SIL proves</u>**

Within the declared host configuration, SIL can reveal differences caused by:

- code-generation transformations;
- compiler behaviour;
- generated interface handling;
- numeric implementation differences.

## **<u>What SIL does not prove</u>**

- target processor timing;
- target compiler equivalence;
- hardware I/O behaviour;
- interrupt or scheduler behaviour;
- stack safety;
- thermal or electrical behaviour;
- certification.
