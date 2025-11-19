
A blockchain-based platform where professionals receive token rewards when their skills are endorsed by verified peers in their industry.

## Overview

This system creates a trustworthy skill verification mechanism where professionals can list their competencies, and verified endorsers can validate those skills through blockchain transactions. Each endorsement triggers a token reward, creating an incentive structure that promotes authentic skill validation.

## Core Features

### Professional Profiles
- Register as a professional with skill listings
- Track total endorsements received per skill
- Accumulate token rewards from endorsements
- View complete endorsement history

### Verified Endorsers
- Register as a verified endorser in specific domains
- Build reputation through successful endorsements
- Track endorsement activity
- Earn credibility scores

### Skill Categories
- Define distinct skill domains
- Set endorsement reward rates per skill
- Monitor total endorsements per category
- Track token distribution

### Token Economics
- Automated reward distribution
- Configurable reward amounts per skill type
- Transparent token flow tracking
- Built-in anti-spam mechanisms

## Smart Contract Functions

### Administrative
- `initialize-contract`: Set up contract owner and parameters
- `add-skill-category`: Create new skill categories with reward rates
- `update-reward-amount`: Modify token rewards for specific skills
- `register-endorser`: Approve endorsers for specific domains
- `toggle-endorser-status`: Enable or disable endorser accounts

### Professional Actions
- `register-professional`: Create professional profile with skills
- `add-skill-to-profile`: Expand skill portfolio
- `withdraw-rewards`: Claim accumulated tokens
- `view-profile`: Check endorsement stats

### Endorser Actions
- `endorse-skill`: Validate a professional's skill (triggers reward)
- `batch-endorse`: Validate multiple skills efficiently
- `view-endorsement-history`: Review past validations

### Query Functions
- `get-professional-stats`: Retrieve endorsement counts and rewards
- `get-skill-category-info`: View skill details and reward rates
- `get-endorser-reputation`: Check endorser credibility metrics
- `verify-endorsement`: Confirm specific endorsement records

## Technical Details

### Data Structures
- Professional profiles with skill mappings
- Endorser registrations with domain specializations
- Skill category configurations
- Endorsement transaction records

### Security Features
- Endorser verification requirements
- Duplicate endorsement prevention
- Minimum cooldown periods between endorsements
- Owner-controlled administrative functions

## Setup

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Start console for manual testing
clarinet console
```

## Usage Example

```clarity
;; Register as a professional
(contract-call? .skill-endorsement-system register-professional "Jane Developer")

;; Add skills to profile
(contract-call? .skill-endorsement-system add-skill-to-profile u1) ;; Rust programming

;; Endorser validates the skill
(contract-call? .skill-endorsement-system endorse-skill 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Professional claims rewards
(contract-call? .skill-endorsement-system withdraw-rewards)
```

## Configuration

Modify `Clarinet.toml` to adjust network settings and deployment parameters.

## Token Model

Each skill endorsement distributes a predetermined token amount to the endorsed professional. The reward structure incentivizes authentic validation while maintaining token economy sustainability.

## License

MIT
