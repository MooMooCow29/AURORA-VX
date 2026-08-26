# **<u>Requirements and Traceability</u>**

*Requirements are treated as controlled engineering objects rather than explanatory prose.*

## **<u>1. Requirement Files</u>**

The main database is:

```text
requirements/requirements_v2.csv
```

The verification map is:

```text
requirements/verification_map.csv
```

The repository currently contains 35 requirements. Thirty-three are implemented and mapped to test artifacts. Two physical-hardware requirements remain planned.

## **<u>2. Identifier Scheme</u>**

Prefixes indicate requirement level or purpose:

| Prefix | Meaning |
|---|---|
| STK | Stakeholder or project-level objective |
| SYS | System behaviour or margin |
| SWR | Software requirement |
| VNV | Verification requirement |

The numerical suffix is stable. Existing identifiers should not be reused for a different requirement.

## **<u>3. Required Fields</u>**

Each requirement records:

- Requirement identifier.
- Parent identifier.
- Level.
- Owning component.
- Requirement statement.
- Verification method.
- Pass criterion.
- Criticality.
- Status.

Statements should use `shall` and describe one testable behaviour.

## **<u>4. Status Values</u>**

Use:

- `Implemented` when source and a verification mapping exist.
- `Planned` when the capability is accepted into the roadmap but not implemented.
- `Deferred` only with a documented rationale.
- `Retired` when superseded and retained for history.

A planned requirement is not a failed implemented requirement. It must remain visibly pending.

## **<u>5. Verification Mapping</u>**

Each implemented requirement must map to:

- A test or validation source artifact.
- An expected generated evidence artifact.
- A verification type.

The traceability gate verifies that the requirement exists, the mapped source artifact exists and the hierarchy has no missing parent.

## **<u>6. Changing a Requirement</u>**

A change must include:

1. Rationale.
2. Updated statement or threshold.
3. Impacted architecture and interfaces.
4. Updated verification mapping.
5. Regression test.
6. Release-note entry.

Do not lower a limit only because the current implementation fails.

## **<u>7. Physical Requirements</u>**

`VNV-PHY-770` and `VNV-HIL-780` remain planned. They require evidence from an actual STM32-class target and a closed-loop hardware session. Host-process evidence cannot be substituted.
