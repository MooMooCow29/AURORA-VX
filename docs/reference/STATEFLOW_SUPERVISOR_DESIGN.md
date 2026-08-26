# **<u>Stateflow mission-supervisor design</u>**

## **<u>Responsibility</u>**

The Stateflow component owns discrete mission-mode transitions. It does not
calculate continuous control commands.

## **<u>Inputs</u>**

- mission ready;
- navigation denied;
- confirmed rotor fault;
- low-energy condition;
- operator safe-land command;
- final mission leg;
- landed confirmation.

## **<u>Outputs</u>**

- encoded mode;
- diversion request;
- landing request.

## **<u>States</u>**

| Code | State | Intent |
|---:|---|---|
| 0 | PRE_FLIGHT | Inhibit mission progression until ready |
| 1 | TAKEOFF | Initial climb phase |
| 2 | MISSION | Nominal route execution |
| 3 | DEGRADED_NAV | Reduced operation during navigation denial |
| 4 | DIVERT | Proceed to predeclared alternate |
| 5 | LANDING | Planned terminal descent |
| 6 | CONTROLLED_LANDING | Operator or contingency landing |
| 7 | COMPLETE | Safe terminal state |

## **<u>Qualification philosophy</u>**

A single continuous simulation cannot independently prove every branch because
an irreversible transition such as DIVERT prevents later testing of the normal
recovery path. Therefore, the qualification uses five fresh chart instances:

1. nominal mission;
2. navigation denial and recovery;
3. rotor-fault diversion;
4. energy diversion;
5. operator-controlled landing.

Coverage data are combined across those independent scenarios.

## **<u>Design restrictions</u>**

- Fault inputs are already confirmed by health monitoring.
- The chart does not use plant truth.
- Emergency transitions must take precedence over nominal progression.
- Recovery from navigation denial is permitted; recovery from confirmed
  diversion is intentionally not permitted in v2.1.
