# Metronome - Precision Nutrition Measurement & Tracking

A Clarity smart contract built on the Stacks blockchain that provides precision measurement standards and data validation for nutrition tracking applications. Metronome serves as a subsidiary contract to CalorieMiner, focusing on consistent measurement tracking and data integrity.

## Overview

Metronome establishes a standardized framework for recording, validating, and tracking nutrition measurements with high precision and consistency. The contract implements measurement standards, unit conversions, and consistency validation to ensure reliable nutrition data across applications.

## Core Features

### Precision Measurement System
- Records nutrition measurements with configurable precision (default: 2 decimal places)
- Supports 10 measurement types: calories, protein, carbohydrates, fats, fiber, sodium, sugar, water, weight, and portions
- Handles 10 unit types: grams, milligrams, milliliters, ounces, cups, tablespoons, teaspoons, pounds, kilograms, and liters

### Consistency Tracking
- Validates measurement consistency against user's historical data
- Configurable variance threshold (default: 5% deviation allowed)
- Tracks consistency violations and maintains dynamic consistency scores
- Requires minimum sample size before applying consistency checks

### Data Validation & Standards
- Predefined measurement standards with minimum and maximum value ranges
- Built-in unit conversion system with precision factors
- Confidence scoring (1-100) for each measurement entry
- Source tracking for data provenance (manual entry, barcode scanner, API, etc.)

### User Statistics & Analytics
- Comprehensive statistics per user per measurement type
- Tracks average, minimum, maximum values for each measurement category
- Daily consistency logging with violation tracking
- Measurement history and trend analysis

## Smart Contract Architecture

### Data Maps
- `measurement-standards`: Defines validation rules and ranges for each measurement type
- `precision-measurements`: Stores individual measurement records with metadata
- `user-measurement-stats`: Maintains aggregated statistics per user per measurement type
- `measurement-consistency-log`: Daily logs of measurement consistency and violations
- `unit-conversion-rates`: Conversion factors between different measurement units

### Key Functions

#### Public Functions
- `record-measurement`: Records a new precision measurement with validation
- `validate-measurement`: Validates existing measurements (authorized validators only)
- `initialize-measurement-standards`: Sets up default measurement parameters
- `initialize-conversion-rates`: Configures unit conversion factors

#### Read-Only Functions
- `get-user-measurement-summary`: Retrieves comprehensive user statistics
- `get-precision-measurement`: Fetches specific measurement details
- `convert-units`: Performs unit conversions with precision handling
- `calculate-precision-value`: Applies precision factors to raw values

#### Administrative Functions
- `authorize-validator`: Grants validation privileges to trusted addresses
- `update-measurement-precision`: Modifies global precision settings
- `update-consistency-threshold`: Adjusts consistency validation parameters
- `set-contract-paused`: Emergency pause functionality

## Measurement Types

1. **Calories** (measurement-type-calories): Energy content measurement
2. **Protein** (measurement-type-protein): Protein content in grams
3. **Carbohydrates** (measurement-type-carbs): Carbohydrate content in grams
4. **Fats** (measurement-type-fats): Fat content in grams
5. **Fiber** (measurement-type-fiber): Dietary fiber content
6. **Sodium** (measurement-type-sodium): Sodium content measurement
7. **Sugar** (measurement-type-sugar): Sugar content measurement
8. **Water** (measurement-type-water): Hydration tracking in milliliters
9. **Weight** (measurement-type-weight): Body weight measurements
10. **Portion** (measurement-type-portion): Portion size measurements

## Unit Types

1. **Grams** (unit-grams): Standard metric weight unit
2. **Milligrams** (unit-milligrams): Smaller metric weight unit
3. **Milliliters** (unit-milliliters): Standard metric volume unit
4. **Ounces** (unit-ounces): Imperial weight unit
5. **Cups** (unit-cups): Volume measurement unit
6. **Tablespoons** (unit-tablespoons): Cooking measurement unit
7. **Teaspoons** (unit-teaspoons): Smaller cooking measurement unit
8. **Pounds** (unit-pounds): Imperial weight unit
9. **Kilograms** (unit-kilograms): Larger metric weight unit
10. **Liters** (unit-liters): Larger metric volume unit

## Usage Examples

### Recording a Measurement
```clarity
(contract-call? .Metronome record-measurement 
  u1        ;; measurement-type (calories)
  u250      ;; raw-value (250 calories)
  u1        ;; unit (grams)
  "manual"  ;; source
  u95)      ;; confidence-score (95%)
```

### Converting Units
```clarity
(contract-call? .Metronome convert-units 
  u100  ;; value (100)
  u1    ;; from-unit (grams)
  u2)   ;; to-unit (milligrams)
```

### Retrieving User Statistics
```clarity
(contract-call? .Metronome get-user-measurement-summary 
  'ST1EXAMPLE...)  ;; user-address
```

## Integration with CalorieMiner

Metronome is designed as a subsidiary contract to CalorieMiner and provides:

- **Measurement Validation**: Validates nutrition data before goal processing
- **Data Standardization**: Ensures consistent measurement formats across the ecosystem
- **Precision Handling**: Manages decimal precision to avoid calculation errors
- **Quality Assurance**: Tracks measurement confidence and consistency scores

The CalorieMiner contract can authorize itself to validate measurements and access precision data for goal tracking and reward calculations.

## Error Codes

- `u200`: Owner-only function access error
- `u201`: Requested data not found
- `u202`: Data already exists
- `u203`: Invalid measurement parameters
- `u204`: Unauthorized access attempt
- `u205`: Contract is paused
- `u206`: Invalid precision configuration
- `u207`: Measurement value out of acceptable range
- `u208`: Invalid unit type
- `u209`: Consistency validation violation
- `u210`: Invalid timestamp
- `u211`: Insufficient data for operation

## Security Features

### Access Control
- Owner-only administrative functions
- Authorized validator system for measurement validation
- Integration authorization for CalorieMiner contract

### Data Integrity
- Input validation for all measurement parameters
- Range checking against predefined standards
- Consistency validation against user history
- Immutable measurement records with audit trails

### Emergency Controls
- Contract pause functionality for emergency situations
- Owner-controlled parameter updates
- Validator authorization management
