# solar-pv-mppt-optimization
# Solar PV Maximum Power Point Tracking (MPPT)

A MATLAB-based implementation and comparative evaluation of Perturb & Observe (P&O), Incremental Conductance (INC), and Adaptive Incremental Conductance algorithms under uniform irradiance conditions.

**Competition achievement:** 3rd Place – MPPT Make-a-Thon, among 10 participating teams.

## Project Overview

The objective is to extract maximum available power from a solar PV system by tracking its Maximum Power Point (MPP).

The project analyses a supplied PV I–V dataset and evaluates different MPPT algorithms based on tracking accuracy, convergence, steady-state stability and computational execution time.

## Implemented Algorithms

- **P&O:** Conventional fixed-step Perturb and Observe.
- **INC:** Incremental Conductance using the power-voltage slope condition.
- **Adaptive INC:** Variable-step Incremental Conductance, adjusting its voltage step according to the estimated power-voltage slope.

## Dataset Characteristics

| Parameter | Value |
|---|---:|
| Dataset samples | 10,000 |
| Open-circuit voltage | 540 V |
| Short-circuit current | 40 A |
| Maximum power voltage | 448.8618 V |
| Maximum power current | 37.1397 A |
| Maximum power | 16.67 kW |

## Key Simulation Results

The Adaptive INC implementation achieved:

- 99.768% overall tracking efficiency.
- 99.9997% steady-state tracking efficiency.
- 25 samples to settle within 1% of maximum power.
- 30 samples to settle within 0.1% of maximum power.

*These results are from the static I–V curve simulation and are not hardware validation.*

## Computational Optimisation

Three implementation variants are provided for each algorithm:

1. Original implementation.
2. Optimised implementation using inlined comparisons and reduced operations.
3. Fast implementation using scalar persistent state.

A repeated MATLAB `tic/toc` benchmark compares execution time using warm-up runs, median measurements and percentile ranges. Outputs are checked for equivalence before timing comparisons are accepted.

## Validation

The project includes automated checks for:

- PV dataset characteristics and MPP calculation.
- Controller convergence from multiple starting voltages.
- Equivalence of original and optimised controller outputs.
- Timing benchmark output verification.
- Controller voltage and duty-reference limits.

## Tools

- MATLAB
- MATLAB scripting
- Numerical analysis
- MPPT control algorithms

## Limitations and Future Work

The supplied dataset is a static I–V curve. The simulation does not validate a physical DC-DC converter or dynamic irradiance response.

Future work:
- Dynamic irradiance and temperature testing.
- Simulink converter integration.
- Embedded controller implementation.
- Hardware-in-the-loop validation.
