# Firebase Setup Guide

## Firestore Indexes Setup

The app requires several composite indexes in Firestore. These have been defined in `firestore.indexes.json`.

### Option 1: Deploy via Firebase CLI (Recommended)

1. Install Firebase CLI if not already installed:
   ```bash
   npm install -g firebase-tools
   ```

2. Login to Firebase:
   ```bash
   firebase login
   ```

3. Deploy indexes:
   ```bash
   firebase deploy --only firestore:indexes
   ```

### Option 2: Create Manually in Firebase Console

When you run the app, Firestore will show error messages with direct links to create indexes. Click on those links to create them automatically.

### Required Indexes

The following indexes are required:

1. **Items Collection**
   - Fields: `status` (ASC), `isAvailable` (ASC), `createdAt` (DESC)
   - Used for: Home screen item feed

2. **Bookings Collection (Borrower)**
   - Fields: `borrowerId` (ASC), `createdAt` (DESC)
   - Used for: User's bookings as borrower

3. **Bookings Collection (Owner)**
   - Fields: `ownerId` (ASC), `createdAt` (DESC)
   - Used for: User's bookings as owner

4. **Wallet Transactions**
   - Fields: `userId` (ASC), `timestamp` (DESC)
   - Used for: Transaction history

5. **Messages**
   - Fields: `bookingId` (ASC), `timestamp` (ASC)
   - Used for: Chat messages

6. **Notifications**
   - Fields: `userId` (ASC), `timestamp` (DESC)
   - Used for: User notifications

7. **Notifications (Unread)**
   - Fields: `userId` (ASC), `read` (ASC), `timestamp` (DESC)
   - Used for: Unread notification count

8. **Reviews (Item)**
   - Fields: `itemId` (ASC), `status` (ASC), `createdAt` (DESC)
   - Used for: Item reviews

9. **Reviews (User)**
   - Fields: `revieweeId` (ASC), `status` (ASC), `createdAt` (DESC)
   - Used for: User reviews

10. **Disputes**
    - Fields: `status` (ASC), `createdAt` (DESC)
    - Used for: Dispute management

### Note

Index creation may take a few minutes. The app will work once all indexes are created.


