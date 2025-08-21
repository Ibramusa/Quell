# Quell - Dispute Suppression Smart Contract

**A subsidiary contract to ServiceSats Resolver that focuses on early dispute prevention and rapid resolution**

Quell is a Clarity smart contract designed to "suppress" disputes before they escalate to formal arbitration. It provides quick resolution mechanisms, cooling periods, and automated settlement options for ServiceSats platform disputes.

## Overview

Quell serves as the first line of defense in dispute resolution, offering lightweight alternatives to the comprehensive arbitration system provided by the main Resolver contract. The name "Quell" reflects its primary purpose: to suppress or put an end to disputes through early intervention and rapid resolution.

## Key Features

### Dispute Prevention
- **Mandatory Cooling Period**: 24-hour cooling period before disputes can proceed to mediation
- **Violation Tracking**: Monitors users who abuse the dispute system
- **Auto-Resolution**: Automatic settlement for compatible parties with matching preferences

### Quick Resolution System
- **Fast Proposals**: Low-cost resolution proposals with minimal fees (1 STX)
- **Immediate Acceptance**: Parties can quickly accept proposed resolutions
- **Community Voting**: Simple voting mechanism for resolution consensus
- **Time-bound Process**: Automatic escalation if resolution isn't reached

### Mediation Framework
- **Mediator Registration**: Anyone can become a mediator by staking STX
- **Reputation System**: Mediators build reputation through successful resolutions
- **Preferred Selection**: Parties can request specific mediators
- **Performance Tracking**: Tracks resolution success rates and average resolution time

### Integration & Escalation
- **Seamless Handoff**: Unresolved disputes automatically escalate to Resolver contract
- **Dispute ID Continuity**: Maintains consistent dispute identification across contracts
- **Fee Structure**: Progressive fees encourage quick resolution

## Contract Architecture

### Core Data Structures

**Quick Disputes**
- Client and freelancer principals
- Dispute amount and description
- Status tracking (Active, Cooling, Mediation, Resolved, Escalated)
- Timeline management (creation, cooling end, resolution deadline)
- Resolution details and amounts

**Mediators**
- Address and profile information
- Status (Active, Busy, Inactive)
- Performance metrics (total cases, success rate, average time)
- Stake amount and reputation score

**Auto-Resolution Settings**
- User preferences for automatic dispute resolution
- Maximum amount thresholds
- Preferred resolution types
- Partial payment acceptance settings

### Key Functions

#### Dispute Management
- `create-quick-dispute`: Initialize a new dispute with cooling period
- `propose-resolution`: Suggest settlement terms and amounts
- `accept-resolution`: Accept proposed resolution to close dispute
- `escalate-dispute`: Move unresolved dispute to Resolver contract

#### Mediation System
- `register-mediator`: Become a mediator by staking STX
- `request-mediation`: Request professional mediation services
- `vote-resolution`: Community voting on dispute outcomes

#### User Preferences
- `set-auto-resolution`: Configure automatic resolution preferences

#### Administrative Functions
- `set-quick-resolution-fee`: Update resolution fees
- `set-cooling-period`: Modify cooling period duration
- `set-auto-resolution-threshold`: Adjust auto-resolution limits
- `withdraw-fees`: Contract owner fee withdrawal

## Usage Workflow

### Standard Dispute Process

1. **Dispute Creation**
   - Either party creates a dispute with description and amount
   - Automatic 24-hour cooling period begins
   - System checks for auto-resolution compatibility

2. **Cooling Period**
   - Prevents immediate escalation
   - Allows emotions to settle
   - Auto-resolution may trigger for compatible parties

3. **Resolution Phase**
   - Parties can propose settlements
   - Quick acceptance mechanism available
   - Community voting for complex cases

4. **Mediation (Optional)**
   - Professional mediator assignment
   - Structured resolution process
   - Reputation-based mediator selection

5. **Escalation (If Needed)**
   - Automatic escalation to Resolver contract
   - Formal arbitration process begins
   - Full dispute context preserved

### Auto-Resolution System

Users can enable automatic resolution for disputes under certain thresholds:

- Set maximum auto-resolution amount
- Choose preferred resolution type (refund, split, etc.)
- Enable partial payment acceptance
- System automatically resolves compatible disputes

## Economic Model

### Fee Structure
- **Quick Resolution**: 1 STX base fee
- **Mediation Request**: 2 STX (2x quick resolution fee)
- **Mediator Stake**: Minimum 1 STX to register
- **Auto-Resolution Threshold**: 50 STX maximum for automatic processing

### Incentive Alignment
- Low fees encourage early resolution
- Mediator reputation system rewards good performance
- Progressive fee structure discourages frivolous disputes
- Community voting provides democratic oversight

## Security Features

### Access Control
- Contract owner administrative functions
- Party-specific dispute actions
- Mediator registration requirements
- Stake-based participation

### Abuse Prevention
- Cooling period violations tracking
- Reputation-based mediator scoring
- Time-bound process enforcement
- Fee-based spam prevention

### Data Integrity
- Immutable dispute records
- Transparent resolution tracking
- Public mediator performance data
- Auditable fee collection

## Integration with ServiceSats

Quell integrates seamlessly with the broader ServiceSats ecosystem:

- **Resolver Contract**: Escalation path for complex disputes
- **ServiceSats Platform**: Direct integration with freelance transactions
- **Community Governance**: Democratic dispute resolution
- **Economic Incentives**: Aligned with platform token economics

## Contract Deployment

The contract is written in Clarity and designed for deployment on the Stacks blockchain. It uses only standard Clarity libraries and functions for maximum compatibility and security.

### Key Configuration
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Dependencies**: None (uses only standard library)
- **Gas Optimization**: Designed for efficient execution

## Governance

### Community Participation
- Token holders can vote on dispute resolutions
- Mediator registration is permissionless
- Transparent fee and parameter setting
- Democratic oversight of dispute outcomes

### Parameter Management
- Contract owner can adjust key parameters
- Fee structures can be updated based on usage
- Cooling periods adjustable for optimal dispute prevention
- Auto-resolution thresholds can be modified

## Benefits

### For Users
- Fast, low-cost dispute resolution
- Automatic settlement options
- Choice of mediation services
- Clear escalation path

### For the Platform
- Reduced formal arbitration load
- Improved user satisfaction
- Democratic dispute resolution
- Transparent and fair process

### For Mediators
- Earning opportunity through dispute resolution
- Reputation building system
- Flexible participation model
- Performance-based rewards

## Future Enhancements

The Quell contract is designed for extensibility and future improvements:

- Integration with additional resolution mechanisms
- Enhanced reputation algorithms
- Multi-token support for fees and stakes
- Advanced auto-resolution AI integration
- Cross-chain dispute resolution capabilities