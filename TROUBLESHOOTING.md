# Troubleshooting Guide

## Network Connection Issues

### Problem: "Unable to resolve host firestore.googleapis.com"

**Symptoms:**
- Firestore connection errors
- App operates in offline mode
- "Could not reach Cloud Firestore backend" warnings

**Solutions:**

1. **Check Internet Connection**
   - Ensure device/emulator has active internet connection
   - Try opening a browser and visiting google.com
   - Check WiFi/mobile data is enabled

2. **Firebase Configuration**
   - Verify `google-services.json` is in `android/app/` folder
   - Verify `GoogleService-Info.plist` is in `ios/Runner/` folder
   - Ensure Firebase project is active and billing is enabled (if required)

3. **Firebase Console Check**
   - Go to Firebase Console: https://console.firebase.google.com
   - Verify your project exists and is accessible
   - Check Firestore Database is enabled

4. **Emulator Network Issues**
   - If using Android Emulator, try:
     - Cold boot the emulator
     - Check emulator network settings
     - Try using a physical device instead

5. **Firewall/Proxy Issues**
   - Check if firewall is blocking Firebase connections
   - If behind corporate proxy, configure proxy settings
   - Try different network (mobile data vs WiFi)

## Firestore Index Errors

### Problem: "The query requires an index"

**Status:** ✅ **FIXED** - All queries now work without indexes using client-side sorting

**What was changed:**
- Removed `orderBy` from Firestore queries
- Added client-side sorting in all screens
- App now works immediately without creating indexes

**Note:** For better performance in production, you can still create indexes using:
```bash
firebase deploy --only firestore:indexes
```

Or use the links provided in error messages (if any appear).

## App Check Warnings

### Problem: "No AppCheckProvider installed"

**Status:** ⚠️ **WARNING ONLY** - App will work fine

This is just a warning. App Check is optional and not required for development. The app will function normally.

To remove warnings (optional):
1. Enable App Check in Firebase Console
2. Configure App Check provider
3. Add App Check initialization in code

## Performance Issues

### Problem: "Skipped X frames"

**Solutions:**
1. **Reduce Image Sizes**
   - Compress images before upload
   - Use appropriate image resolutions

2. **Optimize Queries**
   - Limit number of documents fetched
   - Use pagination for large lists
   - Create indexes for frequently used queries

3. **Enable Offline Persistence**
   - Firestore offline persistence is enabled by default
   - Data is cached locally for faster access

## Common Issues & Solutions

### Issue: App crashes on startup
- **Solution:** Check Firebase initialization in `main.dart`
- Verify `google-services.json` is properly configured

### Issue: Images not loading
- **Solution:** Check Firebase Storage rules
- Verify image URLs are correct
- Check internet connection

### Issue: Authentication not working
- **Solution:** Enable Email/Password auth in Firebase Console
- Check Firebase Auth rules

### Issue: Location not working
- **Solution:** Grant location permissions
- Check device location services are enabled
- Verify `AndroidManifest.xml` has location permissions

## Getting Help

If issues persist:
1. Check Firebase Console for error logs
2. Review Flutter logs: `flutter logs`
3. Check Firebase status: https://status.firebase.google.com
4. Review Firebase documentation: https://firebase.google.com/docs

