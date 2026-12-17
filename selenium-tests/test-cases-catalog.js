/**
 * Master catalog of 320 Laser IQ Web & Clinical E2E Test Cases.
 * Grounded in the actual screens, validations, Gemini integration,
 * Firebase Auth, Firestore, and Security Rules of laseriq_app.
 */

function buildTestCatalog() {
  const cases = [];
  let seq = 1;

  function add(
    module,
    screen,
    title,
    preconditions,
    steps,
    testData,
    expected,
    priority = 'High',
    automation = 'Automated (Selenium)',
    testKey = null,
  ) {
    const id = `TC-${String(seq).padStart(3, '0')}`;
    seq += 1;
    cases.push({
      id,
      module,
      screen,
      title,
      preconditions,
      steps,
      testData,
      expected,
      status: 'Not Run',
      actualResult: 'Pending live browser run (npm test)',
      priority,
      automation,
      durationMs: '',
      testKey,
    });
  }

  // 1. Web Bootstrap & Responsive Shell (20 cases)
  const bootstrapScenarios = [
    ['Verify web page title is "Laser IQ — Smart Healthcare System"', 'Chrome Desktop (1440x900)', 'Open web app URL', 'URL: http://localhost:8080', 'Document title equals "Laser IQ — Smart Healthcare System"', 'High', 'WEB_TITLE'],
    ['Verify HTML loading splash renders and hides after Flutter first frame', 'Fresh page load', 'Navigate to app root and observe #loading-splash', 'Default browser load', 'Splash fades out and is removed from DOM on flutter-first-frame', 'High', 'SPLASH_HIDE'],
    ['Verify Flutter Web canvas/view mounts cleanly without JS console errors', 'App loaded', 'Inspect browser console logs after boot', 'No network block', 'Zero uncaught runtime errors in console', 'Critical', 'NO_CONSOLE_ERRORS'],
    ['Verify Flutter semantics tree activates for automated/accessibility interaction', 'App loaded', 'Trigger flt-semantics-placeholder click', 'Desktop browser', 'Accessible semantic DOM nodes become queryable', 'Medium', 'SEMANTICS_ACTIVE'],
    ['Verify SplashScreen auto-routes unauthenticated user to LoginScreen', 'No signed-in Firebase user', 'Wait 2 seconds after splash loads', 'Anonymous session', 'Login screen is displayed', 'Critical', 'SPLASH_TO_LOGIN'],
    ['Verify SplashScreen auto-routes verified signed-in user to DashboardScreen', 'Signed-in & emailVerified user', 'Reload browser page', 'Cached Firebase Auth session', 'Dashboard screen loads directly without Login prompt', 'High', 'Manual / Auth Session'],
    ['Verify WebAuthShell displays split-pane layout on wide viewport (>=840px)', 'Viewport 1440x900', 'Open Login screen on desktop browser', 'width: 1440, height: 900', 'Left blue brand panel and right white auth card render side-by-side', 'High', 'WEB_AUTH_SPLIT'],
    ['Verify LoginScreen falls back to mobile Scaffold on narrow viewport (<840px)', 'Viewport 390x844', 'Resize browser to 390x844 on Login screen', 'width: 390, height: 844', 'Mobile AppBar "Login" and single-column form render cleanly', 'Medium', 'MOBILE_AUTH_LAYOUT'],
    ['Verify WebAuthShell displays clinical highlights on left brand panel', 'Desktop viewport', 'Inspect left panel of WebAuthShell', 'width: 1440', 'Displays Periodontal Assessment, LLLT Planning, and Verified Doctor Access', 'Low', 'WEB_AUTH_HIGHLIGHTS'],
    ['Verify Firebase initializes without showing error fallback screen', 'Valid firebase_options.dart', 'Load web app', 'Online network', '"Firebase failed to start" screen is not shown', 'Critical', 'FIREBASE_INIT_OK'],
    ['Verify Web manifest.json loads with Laser IQ metadata', 'Web server active', 'Fetch /manifest.json', 'GET /manifest.json', 'Returns HTTP 200 with name "Laser IQ" and theme_color "#2196F3"', 'Low'],
    ['Verify favicon.png loads without 404 error', 'Web server active', 'Load app and inspect network', 'GET /favicon.png', 'Favicon loads with HTTP 200', 'Low'],
    ['Verify WebAuthShell avoids horizontal overflow at 1024x768', 'Viewport 1024x768', 'Open Login and Signup screens', 'width: 1024, height: 768', 'scrollWidth <= clientWidth with no clipped buttons', 'Medium'],
    ['Verify WebAuthShell avoids horizontal overflow at 1920x1080', 'Viewport 1920x1080', 'Open Login screen on Full HD', 'width: 1920, height: 1080', 'Card stays centered with maxWidth 960 constraint', 'Medium'],
    ['Verify SignupScreen uses WebAuthShell split-pane on desktop', 'Desktop viewport', 'Click Sign Up from Login screen', 'width: 1440', 'Create Account form renders inside right panel of WebAuthShell', 'High', 'SIGNUP_WEB_SHELL'],
    ['Verify SignupScreen uses mobile Scaffold on narrow viewport', 'Viewport 390x844', 'Open Sign Up at 390px width', 'width: 390', 'Mobile AppBar "Create Account" renders cleanly', 'Medium'],
    ['Verify browser back button from SignupScreen returns to LoginScreen', 'On SignupScreen', 'Click browser Back or AppBar Back', 'Navigation stack', 'Returns cleanly to LoginScreen', 'Medium'],
    ['Verify WebAppShell sidebar stays fixed on authenticated screens', 'Logged in, width >= 840', 'Open Dashboard, Patients, Reports, Settings', 'width: 1280', '248px left sidebar stays pinned with active section highlight', 'High', 'Manual / Auth Session'],
    ['Verify WebAppShell collapses sidebar to mobile AppBar below 840px', 'Logged in, width < 840', 'Resize authenticated view to 390px', 'width: 390', 'Standard mobile AppBar renders without sidebar overflow', 'Medium', 'Manual / Auth Session'],
    ['Verify Firestore persistence skips multi-tab conflict gracefully', 'Open app in 2 tabs', 'Load app in second Chrome tab', 'Two browser tabs', 'App boots normally without crashing on persistence settings', 'Medium'],
  ];
  for (const s of bootstrapScenarios) {
    add(
      'Web Bootstrap & Shell',
      'App Shell / Splash',
      s[0],
      s[1],
      s[2],
      s[3],
      s[4],
      s[5],
      s[6] && s[6].startsWith('Manual') ? s[6] : 'Automated (Selenium)',
      s[6] && !s[6].startsWith('Manual') ? s[6] : null,
    );
  }

  // 2. Login & Password Reset (35 cases)
  const loginInvalidInputs = [
    ['Empty email and empty password shows validation error', '', '', 'Please enter email and password', 'Critical', 'LOGIN_EMPTY_BOTH'],
    ['Empty email with non-empty password shows validation error', '', 'Secret@123', 'Please enter email and password', 'High', 'LOGIN_EMPTY_EMAIL'],
    ['Valid email with empty password shows validation error', 'doctor@laseriq.com', '', 'Please enter email and password', 'High', 'LOGIN_EMPTY_PASS'],
    ['Whitespace-only email and password rejected', '   ', '   ', 'Please enter email and password', 'Medium'],
    ['Malformed email without @ symbol shows invalid email error', 'doctortest.com', 'Secret@123', 'Invalid email address!', 'High', 'LOGIN_BAD_EMAIL'],
    ['Malformed email without domain suffix shows invalid email error', 'doctor@laseriq', 'Secret@123', 'Invalid email address!', 'Medium'],
    ['Email with leading/trailing spaces is trimmed before auth call', ' doctor@laseriq.com ', 'WrongPass123', 'Whitespace trimmed; standard auth check executes', 'Medium'],
    ['Unregistered email shows invalid credential or user-not-found error', 'unregistered.doc@laseriq.com', 'TestPass123!', 'Invalid email or password! / No account found', 'High', 'LOGIN_UNREGISTERED'],
    ['Wrong password for registered user shows error SnackBar', 'verified.doc@laseriq.com', 'WrongPass999', 'Invalid email or password! / Wrong password', 'Critical'],
    ['Case-insensitive email lookup succeeds with valid password', 'Doctor@LaserIQ.com', 'ValidPass123!', 'Signs in cleanly (when verified)', 'Low', 'Manual / Auth Session'],
  ];
  for (const l of loginInvalidInputs) {
    add(
      'Authentication - Login',
      'LoginScreen',
      l[0],
      'User is on LoginScreen',
      '1. Enter email\n2. Enter password\n3. Click Login button',
      `email="${l[1]}", password="${l[2]}"`,
      l[3],
      l[4],
      l[5] ? 'Automated (Selenium)' : 'Automated / Auth Test',
      l[5] || null,
    );
  }

  const loginFeatures = [
    ['Password field masks characters by default (obscureText=true)', 'On LoginScreen', 'Inspect password input type attribute', 'Default state', 'Password input masks characters', 'High', 'LOGIN_MASK_DEFAULT'],
    ['Clicking visibility toggle reveals password in plain text', 'Password entered', 'Click eye icon suffix on Password field', 'password="MyPass123"', 'Password input unmasks characters', 'High', 'LOGIN_TOGGLE_SHOW'],
    ['Clicking visibility toggle twice re-masks password', 'Password unmasked', 'Click eye icon suffix twice', 'password="MyPass123"', 'Password input returns to masked state', 'Medium', 'LOGIN_TOGGLE_HIDE'],
    ['Pressing Enter inside password field submits login form', 'Credentials entered', 'Focus Password field and press Enter', 'onSubmitted callback', 'Triggers _login() submission', 'Medium'],
    ['Login button disables and shows spinner while request is in flight', 'Valid format credentials', 'Click Login and observe button state', 'isLoading = true', 'Button disabled with CircularProgressIndicator', 'Medium'],
    ['Unverified email account is blocked from accessing Dashboard', 'Signed up but email not verified', 'Log in with unverified account', 'emailVerified == false', 'Orange SnackBar: "Please verify your email first. Check your inbox!"', 'Critical'],
    ['Verified doctor login creates/updates users/{uid} profile in Firestore', 'Verified email account', 'Log in with valid credentials', 'Verified credentials', 'ensureUserProfile() writes uid, name, email, role="doctor", timestamps', 'Critical', 'Manual / Auth Session'],
    ['Verified doctor login navigates to DashboardScreen with user email', 'Verified email account', 'Log in with valid credentials', 'Verified credentials', 'Navigates via pushReplacement to Dashboard showing doctor email', 'Critical', 'LOGIN_SUCCESS_DASHBOARD'],
    ['Forgot Password button is visible below password field', 'On LoginScreen', 'Locate "Forgot Password?" text button', 'UI check', 'Button is visible and aligned right', 'High', 'FORGOT_PASS_VISIBLE'],
    ['Clicking Forgot Password opens Reset Password modal dialog', 'On LoginScreen', 'Click "Forgot Password?"', 'Dialog trigger', 'Dialog titled "Reset Password" opens with Email field and Send Link button', 'High', 'FORGOT_PASS_DIALOG'],
    ['Forgot Password dialog pre-fills email from Login email field', 'Email typed on LoginScreen', 'Type email then click "Forgot Password?"', 'email="doc@clinic.com"', 'Dialog email field pre-populated with "doc@clinic.com"', 'Medium', 'FORGOT_PASS_PREFILL'],
    ['Forgot Password dialog Cancel button closes dialog without sending email', 'Reset Password dialog open', 'Click Cancel', 'Cancel action', 'Dialog closes cleanly with no SnackBar error', 'Medium', 'FORGOT_PASS_CANCEL'],
    ['Forgot Password dialog rejects empty email submission', 'Reset Password dialog open', 'Clear email and click Send Link', 'email=""', 'Red SnackBar: "Please enter your email address"', 'High', 'FORGOT_PASS_EMPTY'],
    ['Forgot Password dialog handles invalid email format error', 'Reset Password dialog open', 'Enter "bad-email" and click Send Link', 'email="bad-email"', 'Red SnackBar: "Invalid email address"', 'High'],
    ['Forgot Password dialog handles unregistered email error', 'Reset Password dialog open', 'Enter unknown email and click Send Link', 'email="none@laseriq.com"', 'Red SnackBar: "No account found with this email"', 'Medium'],
    ['Forgot Password dialog sends reset email for valid account', 'Registered doctor email', 'Enter valid email and click Send Link', 'email="registered@laseriq.com"', 'Green SnackBar: "Password reset email sent to ..."', 'High', 'Manual / Auth Session'],
    ['Send Link button disables and shows spinner while sending reset email', 'Reset Password dialog open', 'Click Send Link', 'sending = true', 'Button disabled with 18x18 white CircularProgressIndicator', 'Low'],
    ['Sign Up button navigates from LoginScreen to SignupScreen', 'On LoginScreen', 'Click Sign Up button', 'Button click', 'Navigates to SignupScreen ("Create Account")', 'Critical', 'NAV_TO_SIGNUP'],
    ['Rapid double-click on Login does not trigger duplicate navigation', 'On LoginScreen', 'Double-click Login rapidly', 'isLoading guard', 'Second tap ignored while isLoading is true', 'Medium'],
    ['Failed login resets isLoading back to false so user can retry', 'Wrong password error', 'Observe Login button after error SnackBar', 'Auth failure', 'Button re-enables with "Login" text', 'High'],
    ['Login error messages never expose raw Firebase stack traces', 'Auth failure', 'Inspect SnackBar text on wrong password', 'FirebaseAuthException', 'Friendly error message shown without internal stack trace', 'Medium'],
    ['No password is stored in localStorage or Firestore after login', 'Successful login', 'Inspect Firestore users/{uid} and browser storage', 'Post-login audit', 'No password field exists anywhere in Firestore', 'Critical', 'Manual / Security'],
    ['User cannot reach Dashboard by modifying route after logout', 'User logged out', 'Attempt navigating back after Logout', 'pushAndRemoveUntil', 'Navigation stack cleared; remains on LoginScreen', 'High'],
    ['Logout button on Dashboard clears PatientStorage cache', 'Logged in with patients', 'Click Logout and confirm', 'Confirm Logout', 'PatientStorage.clearCache() empties cached patients list', 'High', 'Manual / Auth Session'],
    ['Logout confirmation Cancel keeps user on DashboardScreen', 'Logged in', 'Click Logout then Cancel', 'Cancel button', 'Dialog dismisses and user stays on Dashboard', 'Medium'],
  ];
  for (const f of loginFeatures) {
    add(
      'Authentication - Login',
      'LoginScreen',
      f[0],
      f[1],
      f[2],
      f[3],
      f[4],
      f[5],
      f[6] && f[6].startsWith('Manual') ? f[6] : 'Automated (Selenium)',
      f[6] && !f[6].startsWith('Manual') ? f[6] : null,
    );
  }

  // 3. Sign Up & Email Verification (30 cases)
  const signupCases = [
    ['Verify all 5 fields render on SignupScreen (Full Name, Email, Phone, Password, Confirm)', 'On SignupScreen', 'Inspect form fields', 'UI check', 'All 5 fields and Create Account button are visible', 'High', 'SIGNUP_FIELDS_VISIBLE'],
    ['Empty Full Name triggers "Please fill all fields" error', 'On SignupScreen', 'Leave Full Name blank, fill others, click Create Account', 'name=""', 'Red SnackBar: "Please fill all fields"', 'High', 'SIGNUP_EMPTY_ALL'],
    ['Empty Email triggers "Please fill all fields" error', 'On SignupScreen', 'Leave Email blank and submit', 'email=""', 'Red SnackBar: "Please fill all fields"', 'High'],
    ['Empty Phone Number triggers "Please fill all fields" error', 'On SignupScreen', 'Leave Phone blank and submit', 'phone=""', 'Red SnackBar: "Please fill all fields"', 'High'],
    ['Empty Password triggers "Please fill all fields" error', 'On SignupScreen', 'Leave Password blank and submit', 'password=""', 'Red SnackBar: "Please fill all fields"', 'High'],
    ['Empty Confirm Password triggers "Please fill all fields" error', 'On SignupScreen', 'Leave Confirm Password blank and submit', 'confirm=""', 'Red SnackBar: "Please fill all fields"', 'High'],
    ['Mismatched Password and Confirm Password shows error', 'On SignupScreen', 'Enter different passwords and click Create Account', 'pw="Test1234", confirm="Test9999"', 'Red SnackBar: "Passwords do not match!"', 'Critical', 'SIGNUP_PASS_MISMATCH'],
    ['Password shorter than 6 characters shows length error', 'On SignupScreen', 'Enter 5-char password matching confirm and submit', 'pw="12345"', 'Red SnackBar: "Password must be at least 6 characters!"', 'Critical', 'SIGNUP_WEAK_LEN'],
    ['Password with exactly 6 characters passes client length check', 'On SignupScreen', 'Enter 6-char password and submit', 'pw="Abc123"', 'Passes client validation and calls Firebase Auth', 'Medium'],
    ['Show Password checkbox unmasks both Password and Confirm Password', 'On SignupScreen', 'Check "Show Password" checkbox', 'obscurePassword -> false', 'Both password fields display plain text', 'High', 'SIGNUP_SHOW_PASS'],
    ['Unchecking Show Password re-masks both password fields', 'Show Password checked', 'Uncheck "Show Password" checkbox', 'obscurePassword -> true', 'Both password fields mask characters', 'Medium'],
    ['Invalid email format displays "Invalid email address!"', 'On SignupScreen', 'Enter "notanemail" and valid passwords, submit', 'email="notanemail"', 'Red SnackBar: "Invalid email address!"', 'High'],
    ['Already-registered email displays "This email is already registered"', 'Existing email in Auth', 'Submit existing email', 'email="existing@laseriq.com"', 'Red SnackBar: "This email is already registered. Please login!"', 'High'],
    ['Successful signup calls updateDisplayName and sendEmailVerification', 'Unique valid email', 'Fill all fields and submit', 'Valid new user data', 'Verify Your Email modal dialog opens with registered email', 'Critical', 'Manual / Auth Session'],
    ['Verify Your Email dialog is non-dismissible outside tap', 'Verify dialog open', 'Click outside dialog backdrop', 'barrierDismissible: false', 'Dialog remains open until "Go to Login" clicked', 'Medium'],
    ['Clicking "Go to Login" in Verify dialog returns to LoginScreen', 'Verify dialog open', 'Click "Go to Login"', 'Button click', 'Closes dialog and pops back to LoginScreen', 'High'],
    ['Clicking "Login" link at bottom of SignupScreen pops back to LoginScreen', 'On SignupScreen', 'Click "Login" link', 'Link click', 'Navigates back to LoginScreen', 'Medium', 'SIGNUP_BACK_TO_LOGIN'],
    ['Signup does not write user password to Firestore', 'Successful signup', 'Inspect users/{uid} after verification & login', 'Security audit', 'No password field written to Firestore', 'Critical'],
    ['Pending phone number from signup persists into users/{uid} on first verified login', 'Signup -> verify -> login', 'Check Firestore users/{uid}.phone', 'phone="9876543210"', 'users/{uid}.phone equals "9876543210"', 'Medium'],
    ['Create Account button shows loading spinner during Firebase call', 'Valid signup inputs', 'Click Create Account and observe button', 'isLoading = true', 'Spinner shown and duplicate clicks prevented', 'Medium'],
    ['Special characters in Full Name (e.g., Dr. A. K. Rao) are accepted', 'On SignupScreen', 'Enter "Dr. A. K. Rao"', 'name="Dr. A. K. Rao"', 'Accepted and saved to displayName', 'Low'],
    ['Numeric and + prefix phone numbers are accepted', 'On SignupScreen', 'Enter "+91 9876543210"', 'phone="+91 9876543210"', 'Accepted without error', 'Low'],
    ['Leading/trailing whitespace in signup email is trimmed', 'On SignupScreen', 'Enter " newdoc@clinic.com "', 'Whitespace email', 'Trimmed before createUserWithEmailAndPassword', 'Medium'],
    ['Leading/trailing whitespace in password mismatch check handled consistently', 'On SignupScreen', 'Enter "Pass123 " vs "Pass123"', 'Trailing space', 'Trimmed values match as expected', 'Low'],
    ['Firebase weak-password exception maps to friendly SnackBar', 'Auth rejects password', 'Submit weak password accepted by client', 'weak-password error', 'Red SnackBar: "Password is too weak. Use at least 6 characters!"', 'Medium'],
    ['Browser resize from desktop to mobile preserves typed signup form state', 'Data typed in SignupScreen', 'Resize viewport 1440px -> 390px', 'Responsive switch', 'Controllers keep entered values', 'Low'],
    ['Signup error resets isLoading to false', 'Error during signup', 'Observe Create Account button after error', 'Error recovery', 'Button re-enabled for retry', 'High'],
    ['Verified user cannot create duplicate profile overwriting createdAt', 'Existing users/{uid}', 'Log in again after initial setup', 'Repeat login', 'ensureUserProfile preserves original createdAt timestamp', 'High'],
    ['Doctor role is locked to "doctor" on users/{uid}', 'Verified login', 'Check users/{uid}.role', 'Firestore check', 'role field equals "doctor"', 'Critical'],
    ['Unverified user signing up cannot read or write Firestore collections directly', 'Unverified auth token', 'Attempt Firestore query', 'email_verified=false', 'Firestore Security Rules deny request', 'Critical'],
  ];
  for (const s of signupCases) {
    add(
      'Authentication - Signup',
      'SignupScreen',
      s[0],
      s[1],
      s[2],
      s[3],
      s[4],
      s[5],
      s[6] ? 'Automated (Selenium)' : 'Manual / Auth Session',
      s[6] || null,
    );
  }

  // 4. Dashboard Overview & Navigation (30 cases)
  const dashboardItems = [
    ['Welcome banner displays signed-in doctor email', 'Dashboard loaded', 'Inspect Welcome Back card', 'Verified email', 'Card shows "Welcome Back" and doctor email', 'High'],
    ['Quick Actions displays all 4 cards (New Patient, Patients, Reports, Settings)', 'Dashboard loaded', 'Inspect Quick Actions grid', 'UI check', '4 action cards render (4 cols on desktop, 2x2 on mobile)', 'High'],
    ['Overview shows "--" for all 5 stats when patient list is empty', '0 patients in Firestore', 'Inspect Overview cards', 'patients.isEmpty', 'Total Patients, High Risk, Total Sessions, Avg Healing Score, Last Added all show "--"', 'Critical'],
    ['Recent Activity shows "No activity yet" empty state when no patients exist', '0 patients', 'Scroll to Recent Activity', 'patients.isEmpty', 'Empty state box with inbox icon and "Add a new patient to get started"', 'High'],
    ['Overview Total Patients updates in real time when patient is added', '1 patient added', 'Return to Dashboard after New Patient save', '1 patient', 'Total Patients displays "1"', 'Critical'],
    ['Overview High Risk counts only patients with risk == "High"', 'Mix of Low/Medium/High patients', 'Inspect High Risk card', '2 High, 1 Low', 'High Risk displays "2"', 'High'],
    ['Overview Total Sessions shows completed count when recommendedSessions is null', 'Patients with completed sessions', 'Inspect Total Sessions card', 'sessions=3, rec=null', 'Displays "3"', 'High'],
    ['Overview Total Sessions shows "completed / recommended" after AI Analysis', 'Patient with AI Analysis saved', 'Run AI Analysis (5 rec sessions) and check Dashboard', 'completed=1, rec=5', 'Displays "1 / 5"', 'Critical'],
    ['Overview Avg Healing Score shows "--" when no patient has healingScore', 'Patients without AI analysis', 'Inspect Avg Healing Score card', 'healingScore=null', 'Displays "--"', 'High'],
    ['Overview Avg Healing Score computes rounded average across scored patients', 'Patients with scores 90 and 72', 'Inspect Avg Healing Score card', 'scores=[90, 72]', 'Displays "81%"', 'High'],
    ['Overview Last Added displays most recently created patient name', '2 patients created sequentially', 'Inspect Last Added card', 'Newest: "Meera"', 'Displays "Meera"', 'High'],
    ['Recent Activity shows up to 5 latest patients ordered newest-first', '7 patients in Firestore', 'Inspect Recent Activity list', '7 patients', 'Top 5 patient tiles shown with risk colors', 'Medium'],
    ['Clicking a patient tile in Recent Activity opens PatientProfileScreen', 'At least 1 patient', 'Click patient tile in Recent Activity', 'Patient row click', 'Navigates to that patient profile', 'High'],
    ['Clicking New Patient card navigates to NewPatientScreen', 'On Dashboard', 'Click New Patient card', 'Card click', 'Opens NewPatientScreen', 'High'],
    ['Clicking Patients card navigates to PatientsScreen', 'On Dashboard', 'Click Patients card', 'Card click', 'Opens PatientsScreen', 'High'],
    ['Clicking Reports card navigates to ReportsScreen', 'On Dashboard', 'Click Reports card', 'Card click', 'Opens ReportsScreen', 'High'],
    ['Clicking Settings card navigates to SettingsScreen', 'On Dashboard', 'Click Settings card', 'Card click', 'Opens SettingsScreen', 'High'],
    ['Web sidebar Dashboard link stays active when on Dashboard', 'Desktop >=840px', 'Inspect sidebar highlight', 'WebNavSection.dashboard', 'Dashboard nav item highlighted in blue pill', 'Medium'],
    ['Web sidebar New Patient link opens NewPatientScreen', 'Desktop >=840px', 'Click New Patient in sidebar', 'Sidebar click', 'Opens NewPatientScreen cleanly', 'High'],
    ['Web sidebar Patients link opens PatientsScreen', 'Desktop >=840px', 'Click Patients in sidebar', 'Sidebar click', 'Opens PatientsScreen cleanly', 'High'],
    ['Web sidebar Reports link opens ReportsScreen', 'Desktop >=840px', 'Click Reports in sidebar', 'Sidebar click', 'Opens ReportsScreen cleanly', 'High'],
    ['Web sidebar Settings link opens SettingsScreen', 'Desktop >=840px', 'Click Settings in sidebar', 'Sidebar click', 'Opens SettingsScreen cleanly', 'High'],
    ['Web sidebar displays doctor email in verified user pill', 'Desktop >=840px', 'Inspect bottom of sidebar', 'Signed-in doctor', 'Shows verified shield icon and doctor email', 'Medium'],
    ['Dashboard stream updates automatically after deleting a patient', '2 patients -> delete 1', 'Delete patient in profile and return', '1 remaining', 'Total Patients decrements from 2 to 1 automatically', 'High'],
    ['Dashboard displays sync error banner gracefully on Firestore permission error', 'Simulated rules failure', 'Observe Dashboard under error state', 'Stream error', 'Red inline sync banner displays without crashing UI', 'Medium'],
    ['System Login Successful and Secure Access Enabled activity tiles render', 'Dashboard loaded', 'Scroll to bottom of Recent Activity', 'Static tiles', 'Both system tiles render below patient activity', 'Low'],
    ['Dashboard survives browser refresh and reloads data from Firestore', 'Logged in with patients', 'Press F5 / Reload browser', 'Persisted session', 'Reloads Dashboard with all Firestore patients intact', 'Critical'],
    ['Two different doctor accounts see completely isolated dashboard metrics', 'Doctor A & Doctor B', 'Add patient in A, log out, log in as B', 'Per-UID isolation', 'Doctor B Dashboard shows "--" / only B patients', 'Critical'],
    ['Dashboard Overview cards truncate long patient names cleanly with ellipsis', 'Patient name 60 chars', 'Inspect Last Added card', '60-char name', 'Single line with ellipsis; no overflow error', 'Low'],
    ['Logout from Web sidebar signs out and returns to LoginScreen', 'Logged in on Desktop', 'Click sidebar Logout -> confirm', 'Confirm Logout', 'Signs out FirebaseAuth and routes to LoginScreen', 'Critical'],
  ];
  for (const d of dashboardItems) {
    add('Dashboard & Navigation', 'DashboardScreen / WebAppShell', d[0], d[1], d[2], d[3], d[4], d[5], 'Manual / Auth Session');
  }

  // 5. New Patient Intake & Risk Scoring (35 cases)
  const newPatientCases = [
    ['Empty Patient Name shows validation SnackBar', 'On NewPatientScreen', 'Leave name empty, click Save Patient', 'name=""', 'SnackBar: "Please enter patient name"', 'Critical'],
    ['Matching Contact and Alternate Contact is rejected', 'On NewPatientScreen', 'Enter same 10-digit phone in both fields and save', 'contact="9876543210", alt="9876543210"', 'Red SnackBar: "Please enter a different alternate number"', 'High'],
    ['Blank Contact and Alternate Contact defaults to "N/A"', 'On NewPatientScreen', 'Enter name only and save', 'contact="", alt=""', 'Saved patient has contact="N/A", altContact="N/A"', 'Medium'],
    ['Age slider defaults to 25 and updates label dynamically', 'On NewPatientScreen', 'Inspect and slide Age control', 'range 1..100', 'Label updates to selected integer age', 'Medium'],
    ['Age boundary 1 year saves valid patient', 'On NewPatientScreen', 'Set Age slider to 1 and save', 'age=1', 'Patient saved with age=1', 'Medium'],
    ['Age boundary 100 years saves valid patient', 'On NewPatientScreen', 'Set Age slider to 100 and save', 'age=100', 'Patient saved with age=100', 'Medium'],
    ['Gender chips allow Male, Female, Others selection', 'On NewPatientScreen', 'Tap Female then Others', 'gender="Others"', 'Selected chip turns blue with white text', 'Medium'],
    ['Systemic Health Excellent/Good gives 0 risk points', 'Non-smoker, None alcohol, Good hygiene, None med', 'Select Excellent systemic health and save', 'riskScore=0', 'risk="Low", riskScore=0', 'High'],
    ['Systemic Health Fair adds 10 risk points', 'Baseline low-risk profile', 'Select Fair systemic health and save', 'riskScore=10', 'risk="Low", riskScore=10', 'Medium'],
    ['Systemic Health Poor adds 20 risk points', 'Baseline low-risk profile', 'Select Poor systemic health and save', 'riskScore=20', 'risk="Low", riskScore=20', 'Medium'],
    ['Smoking Light Smoker adds 10 risk points', 'Baseline low-risk profile', 'Select Light Smoker and save', 'riskScore=10', 'riskScore increments by 10', 'Medium'],
    ['Smoking Moderate Smoker adds 20 risk points', 'Baseline low-risk profile', 'Select Moderate Smoker and save', 'riskScore=20', 'riskScore increments by 20', 'Medium'],
    ['Smoking Heavy Smoker adds 30 risk points', 'Baseline low-risk profile', 'Select Heavy Smoker and save', 'riskScore=30', 'risk="Medium", riskScore=30', 'High'],
    ['Alcohol Occasional adds 5 risk points', 'Baseline low-risk profile', 'Select Occasional alcohol and save', 'riskScore=5', 'riskScore increments by 5', 'Medium'],
    ['Alcohol Moderate adds 10 risk points', 'Baseline low-risk profile', 'Select Moderate alcohol and save', 'riskScore=10', 'riskScore increments by 10', 'Medium'],
    ['Alcohol Heavy adds 20 risk points', 'Baseline low-risk profile', 'Select Heavy alcohol and save', 'riskScore=20', 'riskScore increments by 20', 'Medium'],
    ['Oral Hygiene Fair adds 10 risk points', 'Baseline low-risk profile', 'Select Fair oral hygiene and save', 'riskScore=10', 'riskScore increments by 10', 'Medium'],
    ['Oral Hygiene Poor adds 20 risk points', 'Baseline low-risk profile', 'Select Poor oral hygiene and save', 'riskScore=20', 'riskScore increments by 20', 'Medium'],
    ['Medication History non-None (e.g., Blood Thinners) adds 10 risk points', 'Baseline low-risk profile', 'Select Blood Thinners and save', 'riskScore=10', 'riskScore increments by 10', 'Medium'],
    ['Combined risk score >= 60 classifies patient as High Risk', 'Heavy Smoker (30) + Heavy Alcohol (20) + Poor Oral Hygiene (20)', 'Save patient', 'score=70', 'risk="High", riskScore=70', 'Critical'],
    ['Combined risk score 30..59 classifies patient as Medium Risk', 'Moderate Smoker (20) + Fair Systemic (10)', 'Save patient', 'score=30', 'risk="Medium", riskScore=30', 'High'],
    ['Combined risk score < 30 classifies patient as Low Risk', 'Light Smoker (10) + Occasional Alcohol (5)', 'Save patient', 'score=15', 'risk="Low", riskScore=15', 'High'],
    ['Maximum combined risk score clamps at 100', 'All max risk factors selected', 'Save patient', 'sum=100', 'riskScore == 100', 'Medium'],
    ['Nutrition options Excellent/Good/Fair/Poor persist to Firestore', 'On NewPatientScreen', 'Select Poor nutrition and save', 'nutrition="Poor"', 'Firestore doc stores nutrition="Poor"', 'Low'],
    ['Previous Treatment options persist to Firestore', 'On NewPatientScreen', 'Select Scaling & Root Planing and save', 'previousTreatment="Scaling & Root Planing"', 'Firestore doc stores previousTreatment', 'Low'],
    ['Two patients with identical names get distinct Firestore document IDs', 'Patient "Ravi Kumar" already exists', 'Create second patient named "Ravi Kumar" with age 45', 'Same name, different ID', 'Both appear separately in Patients list with unique id fields', 'Critical'],
    ['New patient initializes sessions=0 and explanationViewed=false', 'On NewPatientScreen', 'Save new patient', 'Defaults check', 'Firestore doc has sessions=0, explanationViewed=false', 'High'],
    ['New patient sets server createdAt and updatedAt timestamps', 'On NewPatientScreen', 'Save new patient', 'Server timestamps', 'Firestore doc has valid Timestamp for createdAt and updatedAt', 'High'],
    ['New patient sets default clinical fields to "Not assessed" or null', 'On NewPatientScreen', 'Save new patient', 'Clinical defaults', 'pocketDepth/boneLoss/defectType/biotype = "Not assessed"', 'Medium'],
    ['Save Patient button shows spinner and prevents double-submit while saving', 'Valid form', 'Click Save Patient', 'isSaving=true', 'Button label changes to "Saving..." and disables taps', 'Medium'],
    ['Successful patient save shows green SnackBar and navigates back', 'Valid form', 'Click Save Patient', 'Success', 'Green SnackBar "Patient saved successfully!" and screen pops', 'High'],
    ['Web desktop form renders Contact and Alternate Contact side-by-side', 'Viewport >= 840px', 'Inspect NewPatientScreen layout', 'width: 1280', 'Both phone fields align in a 2-column row inside white card', 'Low'],
    ['Patient name exceeding 120 characters is rejected by validation', 'On NewPatientScreen', 'Enter 125-char name and save', 'len=125', 'Red error SnackBar: "Patient name must be 120 characters or fewer."', 'High'],
    ['Offline patient creation queues locally and shows immediately in cache', 'Network offline', 'Add patient while offline', 'Offline persistence', 'Returns within 6s timeout and patient appears in Dashboard/Patients', 'High'],
    ['Patient lastVisit formats as "DD MMM YYYY"', 'On NewPatientScreen', 'Save new patient and inspect lastVisit', 'Current date', 'Matches "16 Dec 2026" format', 'Low'],
  ];
  for (const n of newPatientCases) {
    add('New Patient & Risk', 'NewPatientScreen', n[0], n[1], n[2], n[3], n[4], n[5], 'Manual / Auth Session');
  }

  // 6. Patients List, Search & Filtering (25 cases)
  const patientsCases = [
    ['PatientsScreen displays empty state message when no patients exist', '0 patients', 'Open Patients screen', 'Empty list', 'Displays "No patients found. Add a new patient from dashboard."', 'High'],
    ['PatientsScreen displays all doctor patients in real time', '3 patients in Firestore', 'Open Patients screen', '3 patients', 'All 3 cards render with name, age, gender, and risk badge', 'Critical'],
    ['PatientsScreen displays 2-column grid on desktop (>=840px)', '4+ patients, width >=840px', 'Open Patients screen on desktop', 'width: 1280', 'Cards render in 2-column grid with horizontal search/filter header', 'Medium'],
    ['Search by exact patient name filters list accurately', 'Patients Alice, Bob, Charlie', 'Type "Bob" in search box', 'query="Bob"', 'Only Bob card displays', 'High'],
    ['Search by partial case-insensitive substring works', 'Patient "Ananya Sharma"', 'Type "sharma" in search box', 'query="sharma"', 'Ananya Sharma card displays', 'High'],
    ['Clearing search text restores full patient list', 'Filtered search active', 'Clear search field', 'query=""', 'All patients reappear', 'Medium'],
    ['Filter chip "All" shows Low, Medium, and High risk patients', 'Mixed risk patients', 'Select "All" chip', 'selectedFilter="All"', 'All patients visible', 'Medium'],
    ['Filter chip "Low" shows only Low risk patients', 'Mixed risk patients', 'Select "Low" chip', 'selectedFilter="Low"', 'Only Low risk patients visible', 'High'],
    ['Filter chip "Medium" shows only Medium risk patients', 'Mixed risk patients', 'Select "Medium" chip', 'selectedFilter="Medium"', 'Only Medium risk patients visible', 'High'],
    ['Filter chip "High" shows only High risk patients', 'Mixed risk patients', 'Select "High" chip', 'selectedFilter="High"', 'Only High risk patients visible', 'High'],
    ['Combining search text and risk filter applies AND logic', '2 High risk, 1 matches "Raj"', 'Filter "High" + search "Raj"', 'AND filter', 'Only High risk patient matching "Raj" renders', 'Medium'],
    ['Sort menu "Sort by Name" orders patients alphabetically A-Z', 'Patients Zara, Amit, Mohan', 'Open sort menu -> Sort by Name', 'selectedSort="Name"', 'Order is Amit, Mohan, Zara', 'Medium'],
    ['Sort menu "Sort by Sessions" orders patients by completed sessions descending', 'Patients with 0, 4, 2 sessions', 'Open sort menu -> Sort by Sessions', 'selectedSort="Sessions"', 'Order is 4, 2, 0 sessions', 'Medium'],
    ['Avatar displays uppercase first initial of patient name', 'Patient "rohan"', 'Inspect patient card avatar', 'name="rohan"', 'Avatar shows "R"', 'Low'],
    ['Risk badge colors match Red (High), Orange (Medium), Green (Low)', 'Patients of all 3 risks', 'Inspect risk badges', 'Color check', 'Correct semantic colors applied', 'Low'],
    ['Clicking a patient card opens PatientProfileScreen for that exact patient ID', 'Duplicate-named patients', 'Click second patient card', 'Unique ID passed', 'Profile opens for that specific patient document', 'Critical'],
    ['PatientSearchWidget shows warning banner when 0 patients exist', '0 patients', 'Open any Reports module', 'Empty cache', 'Orange banner: "No patients found. Please add a patient first..."', 'High'],
    ['PatientSearchWidget fetches patients from Firestore if cache is empty', 'Direct navigation after reload', 'Open Reports module and type name', 'Cold cache', 'initState triggers getPatients() and results populate', 'High'],
    ['PatientSearchWidget allows clearing selected patient with X button', 'Patient selected', 'Click close (X) icon on green selected banner', 'onPatientSelected({})', 'Returns to search input and clears downstream UI', 'Medium'],
    ['PatientSearchWidget search dropdown handles 10+ matching patients cleanly', '12 patients', 'Type common letter', 'Scrollable list', 'Dropdown renders cleanly without overflow', 'Low'],
    ['PatientsScreen handles stream error state without crashing', 'Firestore error', 'Observe error message', 'snapshot.hasError', 'Displays red error text gracefully', 'Medium'],
    ['PatientsScreen handles waiting state with loading spinner when cache empty', 'Slow network cold start', 'Open Patients screen', 'ConnectionState.waiting', 'Displays CircularProgressIndicator until data arrives', 'Medium'],
    ['Updates made in PeriodontalScreen reflect immediately in Patients list', 'Patient updated', 'Save periodontal data and check Patients', 'Stream update', 'Cache and list reflect latest updates', 'Medium'],
    ['Deleting a patient removes them immediately from Patients list', '2 patients', 'Delete 1 patient and return', 'Stream update', 'Deleted patient no longer appears', 'High'],
    ['PatientsScreen search preserves state on window resize', 'Search query entered', 'Resize 1280px -> 700px', 'Responsive switch', 'Search query and filtered results preserved', 'Low'],
  ];
  for (const p of patientsCases) {
    add('Patients & Search', 'PatientsScreen / PatientSearchWidget', p[0], p[1], p[2], p[3], p[4], p[5], 'Manual / Auth Session');
  }

  // 7. Patient Profile, Sessions & Deletion (25 cases)
  const profileCases = [
    ['Profile header displays name, age, gender, and contact', 'Patient selected', 'Open PatientProfileScreen', 'Profile load', 'Blue header displays full demographics and initial avatar', 'High'],
    ['Risk Score circular indicator reflects patient riskScore / 100', 'Patient riskScore=70', 'Inspect Risk Score card', 'riskScore=70', 'Progress ring is 70% filled with "70" and "High Risk" pill', 'High'],
    ['Periodontal Conditions card displays pocketDepth, boneLoss, defectType, biotype, severity', 'Patient assessed', 'Inspect Periodontal Conditions card', 'Assessed fields', 'All 5 rows match Firestore document', 'High'],
    ['Treatment History card shows sessions, recommendedSessions, healingScore, healingRate, lastVisit', 'Patient analyzed', 'Inspect Treatment History card', 'History fields', 'All 5 rows match Firestore document', 'High'],
    ['Start New Session button increments completed sessions atomically', 'Patient has 0 sessions', 'Click "Start New Session"', 'sessions: 0 -> 1', 'Sessions Completed updates to "1 Sessions" and writes /sessions doc', 'Critical'],
    ['Start New Session updates lastVisit to today date', 'Old lastVisit date', 'Click "Start New Session"', 'Today date', 'lastVisit updates to today formatted date', 'Medium'],
    ['Start New Session writes timestamped document in /sessions subcollection', 'Session started', 'Check users/{uid}/patients/{id}/sessions', 'Firestore check', 'New doc contains id, patientId, sessionNumber, laser settings, server timestamp', 'Critical'],
    ['Start New Session shows spinner and disables button while recording', 'On profile', 'Click "Start New Session"', '_startingSession=true', 'Button shows "Recording Session..." and prevents double click', 'Medium'],
    ['Clinical Records card shows accurate Recorded Sessions and AI Analyses counts', '2 sessions, 1 analysis', 'Inspect Clinical Records card', 'Subcollection query', 'Shows Recorded Sessions: 2, AI Analyses: 1', 'High'],
    ['Latest Periodontal Image displays thumbnail from lastImageBase64 via Image.memory', 'Image analysis saved (<700KB)', 'Open PatientProfileScreen', 'lastImageBase64 set', 'Renders captured image thumbnail cleanly', 'High'],
    ['Latest Periodontal Image falls back to lastImageUrl if present', 'Legacy imageUrl set', 'Open PatientProfileScreen', 'lastImageUrl set', 'Attempts Image.network with offline error placeholder fallback', 'Low'],
    ['PatientProfileScreen reacts live via ValueListenableBuilder', 'Profile open', 'Update session', 'patientsNotifier', 'UI updates counts immediately without leaving screen', 'High'],
    ['Delete Patient button opens confirmation dialog', 'On PatientProfileScreen', 'Click trash icon in AppBar/header', 'Dialog prompt', 'AlertDialog asks to confirm permanent deletion', 'High'],
    ['Canceling Delete Patient dialog keeps patient record intact', 'Delete dialog open', 'Click Cancel', 'Cancel', 'Patient remains in Firestore and UI', 'Medium'],
    ['Confirming Delete Patient removes patient doc and sessions/analyses subcollections', 'Patient with sessions & analyses', 'Click Delete in confirmation dialog', 'Batch delete', 'Deletes patient + all subcollection docs and pops screen', 'Critical'],
    ['Deleting one duplicate-named patient leaves the other untouched', 'Two "Ravi" patients', 'Delete first "Ravi"', 'ID-scoped delete', 'Second "Ravi" remains intact in Firestore', 'Critical'],
    ['Side-by-side 2-column layout renders Periodontal & History cards on desktop', 'Viewport >= 840px', 'Open PatientProfileScreen on desktop', 'width: 1200', 'Periodontal Conditions and Treatment History render side-by-side', 'Low'],
    ['Back button in WebAppShell header returns to PatientsScreen', 'Desktop profile view', 'Click back arrow in top header', 'Navigator.pop', 'Returns cleanly to PatientsScreen', 'Medium'],
    ['Profile handles missing optional fields gracefully without null crash', 'Minimal patient map', 'Open profile with null healingScore', 'Null fields', 'Shows "--" or "Not set" without throwing', 'High'],
    ['Delete button shows loading spinner while deletion batch executes', 'Confirm delete', 'Observe AppBar icon during delete', '_deleting=true', 'Spinner displayed and button disabled', 'Low'],
    ['Starting multiple sessions increments sessionNumber sequentially (1, 2, 3)', '3 clicks on Start New Session', 'Record 3 sessions', 'Sequential runs', 'Subcollection docs have sessionNumber 1, 2, 3', 'High'],
    ['Session recording error displays red SnackBar without corrupting count', 'Offline or denied rule', 'Trigger error during addSession', 'Error state', 'Red SnackBar shows failure message', 'Medium'],
    ['Risk score 0 renders empty progress ring cleanly', 'riskScore=0', 'Open profile', 'riskScore=0', 'Ring shows 0% with "Low Risk"', 'Low'],
    ['Profile image errorBuilder handles corrupted base64 gracefully', 'Malformed base64', 'Observe image widget', 'errorBuilder', 'Displays "Image preview unavailable" fallback container', 'Low'],
    ['Patient profile updates reflect on Dashboard Overview immediately', 'Session recorded', 'Navigate back to Dashboard', 'Stream sync', 'Dashboard Total Sessions increments by 1', 'Critical'],
  ];
  for (const pr of profileCases) {
    add('Patient Profile & Sessions', 'PatientProfileScreen', pr[0], pr[1], pr[2], pr[3], pr[4], pr[5], 'Manual / Auth Session');
  }

  // 8. Periodontal Conditions Assessment (25 cases)
  const perioCases = [
    ['Saving without selecting a patient shows SnackBar prompt', 'No patient selected', 'Click Save Periodontal Data', 'selectedPatient=null', 'SnackBar: "Please select a patient first"', 'High'],
    ['Pocket Depth slider ranges from 1.0 mm to 12.0 mm in 0.1 steps', 'On PeriodontalScreen', 'Slide Pocket Depth to min and max', '1.0..12.0', 'Label displays "1.0 mm" to "12.0 mm"', 'Medium'],
    ['Bone Loss slider ranges from 0% to 100%', 'On PeriodontalScreen', 'Slide Bone Loss to 45%', '45%', 'Label displays "45%"', 'Medium'],
    ['Defect Type chips allow Suprabony, Infrabony, Furcation, Combined', 'On PeriodontalScreen', 'Select Infrabony', 'defectType="Infrabony"', 'Chip highlights blue', 'Medium'],
    ['Gingival Biotype chips allow Thick, Thin, Mixed', 'On PeriodontalScreen', 'Select Thin', 'biotype="Thin"', 'Chip highlights blue', 'Medium'],
    ['Bleeding on Probing toggles Yes / No', 'On PeriodontalScreen', 'Select Yes', 'bleedingOnProbing="Yes"', 'Chip highlights blue', 'Medium'],
    ['Furcation Involvement allows None, Class I, Class II, Class III', 'On PeriodontalScreen', 'Select Class II', 'furcationInvolvement="Class II"', 'Chip highlights blue', 'Medium'],
    ['Mobility Grade allows Grade 0, Grade 1, Grade 2, Grade 3', 'On PeriodontalScreen', 'Select Grade 2', 'mobilityGrade="Grade 2"', 'Chip highlights blue', 'Medium'],
    ['Procedure Type includes all 7 dental laser procedures', 'On PeriodontalScreen', 'Inspect Procedure Type chips', '7 options', 'Gingivectomy, Pocket Debridement, Frenectomy, Implant Exposure, Biopsy, Crown Lengthening, Flap Surgery', 'High'],
    ['Laser Type includes Diode, Er:YAG, CO2, Nd:YAG', 'On PeriodontalScreen', 'Select Er:YAG', 'laserType="Er:YAG"', 'Chip highlights blue', 'High'],
    ['Saving periodontal data persists all 9 fields to Firestore by patientId', 'Patient selected', 'Set clinical values and click Save Periodontal Data', 'All 9 fields', 'Green SnackBar "Periodontal data saved!" and Firestore updated', 'Critical'],
    ['Periodontal data updates local cache immediately', 'Saved periodontal data', 'Open PatientProfileScreen right after save', 'Cache sync', 'New pocketDepth, boneLoss, defectType, biotype displayed', 'High'],
    ['Save button disables and shows "Saving..." during Firestore write', 'Patient selected', 'Click Save Periodontal Data', 'isSaving=true', 'Button disabled with spinner', 'Medium'],
    ['Selecting X on PatientSearchWidget resets selectedPatient to null', 'Patient selected', 'Click X then click Save', 'Cleared patient', 'Prompts "Please select a patient first"', 'Medium'],
    ['Desktop PeriodontalScreen renders inside centered 880px white card', 'Viewport >= 840px', 'Open Periodontal Conditions on desktop', 'width: 1280', 'Centered white card with WebAppShell sidebar', 'Low'],
    ['Periodontal save updates patient updatedAt timestamp', 'Patient selected', 'Save periodontal data', 'Timestamp', 'updatedAt reflects latest save time', 'Medium'],
    ['Pocket depth formatted as "<val> mm" passes Firestore rules validation', 'pocketDepth=6.5', 'Save periodontal data', '"6.5 mm"', 'Accepted by firestore.rules', 'High'],
    ['Bone loss formatted as "<val>%" passes Firestore rules validation', 'boneLoss=55', 'Save periodontal data', '"55%"', 'Accepted by firestore.rules', 'High'],
    ['Pocket depth > 20 mm rejected by PatientStorage validation', 'Programmatic/tampered call', 'Pass pocketDepth=25', '25 > 20', 'Throws PatientStorageException', 'High'],
    ['Bone loss > 100% rejected by PatientStorage validation', 'Programmatic/tampered call', 'Pass boneLoss=120', '120 > 100', 'Throws PatientStorageException', 'High'],
    ['Subsequent AI Analysis uses newly saved periodontal parameters', 'Saved PD=7.0, BL=50%, Bleeding=Yes', 'Open AI Analysis Result for same patient', 'Severe profile', 'Computes Severe severity, 8 sessions, score 55', 'Critical'],
    ['Subsequent Laser Parameters uses saved procedureType and laserType', 'Saved Flap Surgery + Er:YAG', 'Open Laser Parameters for same patient', 'Er:YAG 2940nm', 'Displays Wavelength 2940 nm and adjusted power', 'High'],
    ['Error during Firestore write shows red SnackBar and re-enables Save button', 'Offline/permission error', 'Save periodontal data', 'Write error', 'Red SnackBar shown and isSaving resets to false', 'Medium'],
    ['Back button in AppBar/Web header returns to ReportsScreen without saving', 'Values modified, not saved', 'Click Back', 'Cancel edit', 'Firestore remains unchanged', 'Low'],
    ['All chip groups wrap cleanly without horizontal overflow on mobile and web', '390px and 1280px', 'Inspect all 7 chip groups', 'Wrap widget', 'Chips wrap into clean rows', 'Low'],
  ];
  for (const pe of perioCases) {
    add('Periodontal Assessment', 'PeriodontalScreen', pe[0], pe[1], pe[2], pe[3], pe[4], pe[5], 'Manual / Auth Session');
  }

  // 9. AI Analysis Result & Healing Prediction (20 cases)
  const aiCases = [
    ['Placeholder message shown before selecting a patient', 'No patient selected', 'Open AI Analysis Result', 'analysis=null', 'Card displays "Select a patient to view their AI analysis."', 'Medium'],
    ['Saving without patient selected shows prompt SnackBar', 'No patient selected', 'Click Save AI Analysis', 'selectedPatient=null', 'SnackBar: "Please select a patient first"', 'High'],
    ['Mild risk score (<2) predicts Mild severity, Fast healing, 3 weeks, 3 sessions, score 90', 'PD=3.0, BL=10%, No bleeding, None furcation, Grade 0', 'Select patient', 'riskScore=0', 'Severity=Mild, Rate=Fast, Weeks=3, Sessions=3, Score=90', 'Critical'],
    ['Moderate risk score (2..4) predicts Moderate severity, Moderate healing, 5 weeks, 5 sessions, score 72', 'PD=5.0 (+1), BL=25% (+1), Bleeding=Yes (+1)', 'Select patient', 'riskScore=3', 'Severity=Moderate, Rate=Moderate, Weeks=5, Sessions=5, Score=72', 'Critical'],
    ['Severe risk score (>=5) predicts Severe severity, Slow healing, 8 weeks, 8 sessions, score 55', 'PD=7.0 (+2), BL=45% (+2), Bleeding=Yes (+1)', 'Select patient', 'riskScore=5', 'Severity=Severe, Rate=Slow, Weeks=8, Sessions=8, Score=55', 'Critical'],
    ['Risk Factors list explains each triggered clinical threshold', 'PD=6.5, BL=40%, Mobility=Grade 2', 'Select patient', 'Multiple risks', 'Displays Deep pockets, Significant bone loss, Tooth mobility items', 'High'],
    ['No risk factors displays fallback text "No significant risk factors identified."', 'Healthy baseline patient', 'Select patient', 'riskScore=0', 'Shows fallback info item', 'Low'],
    ['Recommended tips list renders all 4 clinical recommendations', 'Patient selected', 'Inspect Recommended section', '4 tips', 'Oral hygiene, Avoid smoking, Antimicrobial rinse, Follow LLLT schedule', 'Medium'],
    ['Recommended Laser Parameters grid displays Power, Wavelength, Energy, Fluence, Exposure Time', 'Patient selected', 'Inspect Laser Parameters grid', '5 param cards', 'All 5 cards render (3 cols on desktop, 2 cols on mobile)', 'High'],
    ['Exposure time scales by severity: Mild=30s, Moderate=45s, Severe=60s', 'Mild/Moderate/Severe patients', 'Select each patient and inspect Exposure Time', '30 / 45 / 60 sec', 'Matches severity exposure duration', 'High'],
    ['Save AI Analysis writes record to users/{uid}/patients/{id}/analyses subcollection', 'Patient selected', 'Click Save AI Analysis', 'Subcollection write', 'New analysis doc created with type="ai_analysis" and server timestamp', 'Critical'],
    ['Save AI Analysis updates recommendedSessions, healingScore, diseaseSeverity on patient doc', 'Patient selected', 'Click Save AI Analysis', 'Parent doc update', 'Patient doc updated in Firestore and cache', 'Critical'],
    ['Save AI Analysis updates laserParameters map on patient doc', 'Patient selected', 'Click Save AI Analysis', 'laserParameters map', 'Map saved and passes firestore.rules isValidLaserParameters', 'High'],
    ['Dashboard Avg Healing Score and Total Sessions update after Save AI Analysis', 'AI Analysis saved', 'Return to Dashboard', 'Overview update', 'Avg Healing Score and Total Sessions reflect newly saved values', 'Critical'],
    ['Healing score circular indicator matches percentage (score/100)', 'Score=72', 'Inspect circular indicator', '0.72 progress', 'Displays 72 and 72% arc', 'Medium'],
    ['Clearing selected patient resets AI Analysis screen to placeholder', 'Patient selected', 'Click X on PatientSearchWidget', 'Reset state', 'analysis=null, placeholder card returns', 'Medium'],
    ['Save AI Analysis button shows "Saving..." spinner during Firestore batch write', 'Patient selected', 'Click Save AI Analysis', 'isSaving=true', 'Button disabled with spinner', 'Low'],
    ['TreatmentReportScreen displays updated AI Healing Prediction values after save', 'AI Analysis saved', 'Open Treatment Report for same patient', 'Report sync', 'Shows saved healingScore, healingRate, estimatedWeeks, recommendedSessions', 'High'],
    ['CompleteSummaryScreen timeline count matches saved recommendedSessions', 'AI Analysis saved (8 sessions)', 'Open Complete Summary for same patient', '8 sessions', 'Timeline and bar graph render 8 sessions', 'High'],
    ['Firestore error on Save AI Analysis displays red SnackBar and keeps screen open', 'Write error', 'Click Save AI Analysis', 'Error state', 'Red SnackBar displayed; user can retry', 'Medium'],
  ];
  for (const a of aiCases) {
    add('AI Analysis & Healing', 'AIAnalysisScreen', a[0], a[1], a[2], a[3], a[4], a[5], 'Manual / Auth Session');
  }

  // 10. Laser Parameters & Dosage Calculation (20 cases)
  const laserCases = [
    ['Placeholder message shown before selecting a patient', 'No patient selected', 'Open Laser Parameters', 'predictedParams=null', 'Shows "Select a patient to view AI-recommended laser parameters."', 'Medium'],
    ['Saving without patient selected prompts "Please select a patient first"', 'No patient selected', 'Click Save Laser Parameters', 'selectedPatient=null', 'SnackBar shown', 'High'],
    ['Diode laser predicts 980 nm wavelength', 'Patient laserType="Diode"', 'Select patient', 'Diode', 'Wavelength displays "980 nm"', 'High'],
    ['Er:YAG laser predicts 2940 nm wavelength', 'Patient laserType="Er:YAG"', 'Select patient', 'Er:YAG', 'Wavelength displays "2940 nm"', 'High'],
    ['CO2 laser predicts 10600 nm wavelength', 'Patient laserType="CO2"', 'Select patient', 'CO2', 'Wavelength displays "10600 nm"', 'High'],
    ['Nd:YAG laser predicts 1064 nm wavelength', 'Patient laserType="Nd:YAG"', 'Select patient', 'Nd:YAG', 'Wavelength displays "1064 nm"', 'High'],
    ['Severe diseaseSeverity applies 1.15x power multiplier', 'Diode + Gingivectomy + Severe', 'Select Severe patient', '1.5 * 1.15 = 1.73 W', 'Power displays "1.73 W" or "1.72 W"', 'High'],
    ['Frenectomy and Biopsy use Continuous beam type; others use Pulsed', 'Frenectomy patient', 'Select patient', 'beamType', 'Beam Type displays "Continuous"', 'Medium'],
    ['Application Mode chips toggle Contact/Point, Scanning/Non-Contact, Grid Pattern', 'On LaserParametersScreen', 'Select Grid Pattern', 'applicationMode', 'Chip highlights blue and saves to Firestore', 'Medium'],
    ['Device Efficiency slider (0..100%) recalculates Energy and Fluence live', 'Patient selected', 'Move Device Efficiency from 80% to 50%', 'efficiency=50%', 'Energy and Fluence cards update immediately', 'High'],
    ['Target Tissue Depth slider (0.5..5.0 mm) recalculates Energy and Fluence live', 'Patient selected', 'Move Target Depth from 2.5 to 4.0 mm', 'depth=4.0 mm', 'Energy and Fluence cards increase proportionally', 'High'],
    ['Log as Completed Session switch defaults to true', 'On LaserParametersScreen', 'Inspect SwitchListTile', 'logCompletedSession=true', 'Switch is enabled by default', 'Medium'],
    ['Saving with Log as Completed Session ON writes both /analyses and /sessions and increments sessions', 'Patient sessions=0, switch ON', 'Click Save Laser Parameters', 'Batch + session', 'sessions becomes 1, /analyses and /sessions docs created', 'Critical'],
    ['Saving with Log as Completed Session OFF writes /analyses and patient updates without incrementing sessions', 'Patient sessions=0, switch OFF', 'Toggle switch OFF and save', 'sessions stays 0', 'laserParameters, recommendedSessions, healingScore saved; sessions unchanged', 'High'],
    ['Save writes recommendedSessions and healingScore back so Dashboard updates', 'Unanalyzed patient', 'Save Laser Parameters', 'Dashboard update', 'Dashboard Total Sessions and Avg Healing Score update immediately', 'Critical'],
    ['All 7 procedure presets return valid power and spot size (250-400 um)', 'Patients with each procedure', 'Verify each procedure prediction', '7 procedures', 'No null/NaN values in Energy or Fluence', 'Medium'],
    ['Calculated Values blue card formats Energy in J and Fluence in J/cm2', 'Patient selected', 'Inspect Calculated Values card', '2 decimals', 'Shows "XX.XX J" and "XXXX.XX J/cm²"', 'Medium'],
    ['Save button disables and shows "Saving..." during Firestore writes', 'Patient selected', 'Click Save Laser Parameters', 'isSaving=true', 'Spinner shown; duplicate clicks blocked', 'Low'],
    ['Saved laser parameters appear in Treatment Report Final Dosage Plan', 'Parameters saved', 'Open Treatment Report for same patient', 'Report sync', 'Wavelength, Power, Energy, Fluence, Application Mode match', 'High'],
    ['Clearing patient selection clears predictedParams and hides AI Recommended block', 'Patient selected', 'Click X on PatientSearchWidget', 'Reset', 'Returns to placeholder message', 'Low'],
  ];
  for (const l of laserCases) {
    add('Laser Parameters & LLLT', 'LaserParametersScreen', l[0], l[1], l[2], l[3], l[4], l[5], 'Manual / Auth Session');
  }

  // 11. Image Capture, Gemini Vision & Thumbnails (25 cases)
  const imageCases = [
    ['Choose Option (Camera & Gallery) appears only after patient is selected', 'No patient selected', 'Open Image Capture', 'selectedPatient=null', 'Camera and Gallery buttons are hidden until patient chosen', 'High'],
    ['Missing GEMINI_API_KEY displays exact "--dart-define=GEMINI_API_KEY=..." instruction', 'App built without GEMINI_API_KEY', 'Select patient and pick gallery image', 'geminiApiKey=""', 'Report card shows: "Gemini API key missing. Run the app with --dart-define=GEMINI_API_KEY=..."', 'Critical'],
    ['Gemini request targets gemini-3.5-flash-lite endpoint with x-goog-api-key header', 'GEMINI_API_KEY set', 'Pick image and inspect network request', 'v1beta/models/gemini-3.5-flash-lite:generateContent', 'Header contains x-goog-api-key; API key not in URL query string', 'Critical'],
    ['JPEG image sends inline_data with mime_type "image/jpeg"', 'Pick .jpg dental photo', 'Pick JPEG from Gallery', 'FF D8 FF bytes', 'Payload inline_data.mime_type equals "image/jpeg"', 'High'],
    ['PNG image sends inline_data with mime_type "image/png"', 'Pick .png dental photo', 'Pick PNG from Gallery', '89 50 4E 47 bytes', 'Payload inline_data.mime_type equals "image/png"', 'High'],
    ['Valid clear dental image displays PERIODONTAL ANALYSIS REPORT immediately', 'Valid key + clear dental photo', 'Pick dental image', 'HTTP 200', 'Report card renders immediately with Gum Condition, Pocket Depth, Risk Level', 'Critical'],
    ['Blurry or non-dental image returning IMAGE_NOT_CLEAR displays warning banner', 'Valid key + blurry/cat photo', 'Pick unclear image', 'text=="IMAGE_NOT_CLEAR"', 'Orange "Image Not Clear" warning card displays; not saved as valid report', 'High'],
    ['Non-200 HTTP error (400/403/404/429/500) displays exact status code and error message', 'Invalid/expired key or rate limit', 'Pick image and inspect report card & console', 'HTTP != 200', 'Displays "Gemini API error (<code>): <message>" and logs to console', 'Critical'],
    ['Empty or safety-blocked candidates response does not crash and shows reason', 'Blocked promptFeedback response', 'Receive response with candidates=[]', 'blockReason="SAFETY"', 'Displays "Analysis blocked or empty: SAFETY"', 'High'],
    ['Empty candidate parts text shows finishReason instead of crashing', 'Response with empty parts', 'Receive empty text', 'finishReason="MAX_TOKENS"', 'Displays "Analysis returned no text (MAX_TOKENS)."', 'Medium'],
    ['Analysis text and date save to Firestore without calling Firebase Storage', 'Spark plan (no Storage)', 'Run gallery image analysis', 'No Storage calls', 'No [firebase_storage/unknown] error; report saved to /analyses and patient doc', 'Critical'],
    ['Images compressed to <=800px JPEG (q=70) under 700 KB save imageBase64 to Firestore', '1200x900 dental JPEG', 'Analyze image and inspect Firestore doc', 'compressed < 700KB', 'Analysis doc contains imageBase64 and patient doc has lastImageBase64', 'High'],
    ['Images still >700 KB after compression skip thumbnail and save text only', 'Huge noisy image >700KB compressed', 'Analyze image and inspect Firestore', 'compressed >= 700KB', 'Thumbnail skipped; report text and date still save cleanly', 'Medium'],
    ['Firestore write failure after Gemini success does NOT hide the Gemini report', 'Simulated Firestore failure', 'Analyze image with valid Gemini key', 'Save error', 'Gemini report stays visible; orange warning banner shows Firestore error', 'Critical'],
    ['Green "Saved" badge appears on report card once Firestore write succeeds', 'Successful Gemini + Firestore', 'Observe report card header', 'savedToFirestore=true', 'Green "Saved" pill displays in card header', 'Medium'],
    ['Camera capture stops and disposes CameraController immediately after takePicture()', 'Camera open in Chrome/mobile', 'Tap shutter button', 'Capture complete', 'CameraController disposed, camera=null, showCamera=false before Gemini call', 'Critical'],
    ['Browser camera recording indicator turns off immediately after photo capture on Web', 'Chrome webcam active', 'Capture photo in Chrome', 'stopAllWebMediaTracks()', 'All video MediaStreamTracks stopped; Chrome red recording dot disappears', 'Critical'],
    ['Torch flash turns off before CameraController disposal', 'Mobile with flashOn=true', 'Capture photo or close camera', 'setFlashMode(off)', 'Flash turns off cleanly before dispose()', 'High'],
    ['Close camera button disposes controller and returns to Camera/Gallery choice', 'Live camera open', 'Click "Close camera" button', 'showCamera -> false', 'Camera stops, web tracks stop, Camera/Gallery cards return', 'High'],
    ['Retake button clears captured image and opens a fresh CameraController', 'Captured photo displayed', 'Click "Retake"', 'Fresh _initCamera()', 'Old image cleared and a new CameraController initializes', 'High'],
    ['App pause/inactive releases camera and resume re-initializes if camera view was open', 'Live camera open', 'Minimize/background app then resume', 'AppLifecycleState', 'Camera released on pause and re-opened on resume', 'High'],
    ['Leaving ImageCaptureScreen via Back or Sidebar disposes active CameraController', 'Live camera open', 'Click Back or sidebar item', 'dispose()', 'Camera turns off immediately with no leak', 'Critical'],
    ['Switching front/back camera disposes previous controller before initializing next', 'Device with 2 cameras', 'Tap flip camera icon', '_toggleCamera()', 'Previous controller disposed cleanly before new camera starts', 'Medium'],
    ['No camera on desktop browser shows friendly SnackBar guiding user to Gallery', 'Desktop without webcam', 'Click Camera button', 'cameras.isEmpty', 'SnackBar prompts to use Gallery without crashing', 'Medium'],
    ['Captured image displays with Image.memory on Web without dart:io errors', 'Web browser', 'Pick PNG/JPEG from Gallery', 'Uint8List bytes', 'Captured image preview renders cleanly via Image.memory', 'Critical'],
  ];
  for (const im of imageCases) {
    add('Image Capture & Gemini AI', 'ImageCaptureScreen', im[0], im[1], im[2], im[3], im[4], im[5], 'Manual / Auth Session');
  }

  // 12. Explanation, Treatment Report & Complete Summary (20 cases)
  const reportModuleCases = [
    ['ExplanationScreen shows placeholder before patient selection', 'No patient selected', 'Open Explanation', 'analysis=null', 'Shows "Select a patient to view their personalized explanation."', 'Low'],
    ['ExplanationScreen renders 4 expandable clinical cards for selected patient', 'Patient selected', 'Inspect Explanation cards', '4 cards', 'Risk Factors, Disease Severity Impact, Dosage Adjustments, Safety Constraints', 'High'],
    ['Tapping an Explanation card expands/collapses its detail panel', 'Patient selected', 'Click Risk Factors then click again', 'selectedIndex toggle', 'Card expands then collapses cleanly', 'Medium'],
    ['Save Explanation sets explanationViewed=true in Firestore', 'Patient selected', 'Click Save Explanation', 'explanationViewed=true', 'Green SnackBar and Firestore patient doc updated', 'High'],
    ['Saving Explanation without patient selected shows prompt SnackBar', 'No patient selected', 'Click Save Explanation', 'selectedPatient=null', 'SnackBar: "Please select a patient first"', 'Medium'],
    ['TreatmentReportScreen displays all 5 clinical summary sections for patient', 'Patient selected', 'Open Treatment Report', '5 sections', 'Patient Summary, Risk Assessment, Periodontal Conditions, Final Dosage Plan, Healing Prediction', 'High'],
    ['TreatmentReportScreen reads fallback laser fields from laserParameters map', 'Patient with nested laserParameters', 'Inspect Final Dosage Plan', 'lp fallback', 'Wavelength, Power, Energy, Fluence, Application Mode display accurately', 'Medium'],
    ['TreatmentReportScreen displays "Generated by LaserIQ AI" footer with timestamp', 'Patient selected', 'Scroll to report footer', 'Footer', 'Shows AI attribution and formatted date/time', 'Low'],
    ['Save Treatment Report sets treatmentReportGenerated=true and reportDate in Firestore', 'Patient selected', 'Click Save Treatment Report', 'Firestore update', 'Green SnackBar "Treatment Report saved!" and pops screen', 'High'],
    ['Saving Treatment Report without patient shows prompt SnackBar', 'No patient selected', 'Click Save Treatment Report', 'selectedPatient=null', 'SnackBar: "Please select a patient first"', 'Medium'],
    ['CompleteSummaryScreen displays Patient Risk and Disease Severity top cards', 'Patient selected', 'Open Complete Summary', 'Top cards', 'Shows riskScore and diseaseSeverity/risk', 'Medium'],
    ['CompleteSummaryScreen displays Healing Score hero card and session progress', 'Analyzed patient', 'Inspect Healing Score card', 'score=72, 1/5', 'Shows "72" and "out of 100 (1 / 5 sessions)"', 'High'],
    ['CompleteSummaryScreen Treatment Timeline table renders rows matching recommendedSessions', 'Patient recommendedSessions=5', 'Inspect Treatment Timeline table', '5 rows', 'Session 1..5 rows render with patient wavelength and power', 'High'],
    ['CompleteSummaryScreen Session Progress bar graph renders bars S1..Sn', 'Patient recommendedSessions=3', 'Inspect Session Progress graph', '3 bars', 'Bars S1..S3 render at 33%, 67%, 100%', 'Medium'],
    ['Save Summary sets summaryGenerated=true in Firestore', 'Patient selected', 'Click Save Summary', 'summaryGenerated=true', 'Green SnackBar "Summary saved!" and pops screen', 'High'],
    ['Saving Summary without patient shows prompt SnackBar', 'No patient selected', 'Click Save Summary', 'selectedPatient=null', 'SnackBar: "Please select a patient first"', 'Medium'],
    ['ReportsScreen displays 6 module cards in 3x2 grid on desktop and 2x3 on mobile', 'On ReportsScreen', 'Inspect grid at 1280px and 390px', '6 modules', 'Responsive grid switches cleanly between 3 and 2 columns', 'Medium'],
    ['All 6 ReportsScreen cards navigate to their respective clinical screens', 'On ReportsScreen', 'Click each of the 6 cards', 'Navigation', 'Each card opens the matching screen cleanly', 'High'],
    ['Clinical screens preserve patient data across browser reload', 'All reports saved', 'Reload browser and reopen Treatment Report', 'Persistence', 'All previously saved values reload from Firestore', 'Critical'],
    ['Error on saving Explanation/Report/Summary displays red SnackBar', 'Firestore failure', 'Trigger save error', 'Error handling', 'Red SnackBar displayed and button re-enables', 'Medium'],
  ];
  for (const rm of reportModuleCases) {
    add('Reports & Summaries', 'Explanation / TreatmentReport / CompleteSummary', rm[0], rm[1], rm[2], rm[3], rm[4], rm[5], 'Manual / Auth Session');
  }

  // 13. Settings, Firestore Security & Offline Persistence (20 cases)
  const settingsSecurityCases = [
    ['SettingsScreen loads doctor profile (name, clinic, phone, notifications) from users/{uid}', 'Verified doctor logged in', 'Open SettingsScreen', 'getUserProfile()', 'Personal Details and Notifications reflect Firestore values', 'High'],
    ['Personal Details Edit mode saves doctorName, clinicName, contactNumber to Firestore', 'On SettingsScreen', 'Edit details and click Save', 'Firestore update', 'Green SnackBar "Profile saved!" and persists across reload', 'High'],
    ['App Preferences Notifications toggle persists boolean to users/{uid}', 'On SettingsScreen', 'Toggle Notifications switch', 'notifications=false', 'Subtitle updates and Firestore users/{uid}.notifications updates', 'Medium'],
    ['Data & Storage displays live patient count and calculated MB usage', '3 patients in Firestore', 'Expand Data & Storage tile', 'patientCount=3', 'Displays "Patients stored: 3" and progress bar', 'Medium'],
    ['Clear All Patient Data opens destructive confirmation dialog', 'On SettingsScreen', 'Click "Clear All Patient Data"', 'Dialog', 'AlertDialog warns deletion is permanent', 'High'],
    ['Confirming Clear All Patient Data deletes all patients and subcollections for current doctor', '2 patients exist', 'Click Clear in confirmation dialog', 'clearAllPatients()', 'All doctor patients removed; patientCount becomes 0; Dashboard shows "--"', 'Critical'],
    ['About section displays LaserIQ v1.0.0, developer, support, and privacy info', 'On SettingsScreen', 'Expand About tile', 'Static info', 'All 4 info rows render cleanly', 'Low'],
    ['Firestore rules deny all reads/writes to unauthenticated requests', 'No auth token', 'Attempt read/write on users/{uid}/patients', 'request.auth==null', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Firestore rules deny reads/writes when email_verified is false', 'Signed in but unverified', 'Attempt read/write on users/{uid}', 'email_verified=false', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Firestore rules enforce strict per-doctor UID isolation (cross-UID denied)', 'Doctor A signed in', 'Attempt to read users/{doctorB_uid}/patients', 'uid != doctorB_uid', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Firestore rules reject any document containing a "password" key', 'Verified doctor', 'Attempt write with password field', 'hasNoPasswordField', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Firestore rules reject patient age outside 1..120 or riskScore outside 0..100', 'Verified doctor', 'Attempt write with age=150 or riskScore=150', 'Range check', 'PERMISSION_DENIED returned by Firestore', 'High'],
    ['Firestore rules prevent modifying immutable id or createdAt on patient update', 'Existing patient doc', 'Attempt update changing createdAt or id', 'areImmutableFieldsUnchanged', 'PERMISSION_DENIED returned by Firestore', 'High'],
    ['Firestore rules prevent doctor from escalating role beyond "doctor"', 'Verified doctor', 'Attempt update users/{uid} setting role="admin"', 'role=="doctor"', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Firestore rules allow imageBase64 and lastImageBase64 up to 960,000 chars', 'Verified doctor', 'Save <700KB JPEG base64 thumbnail', 'size <= 960000', 'Write succeeds cleanly', 'High'],
    ['Firestore rules reject base64 string exceeding 960,000 chars', 'Verified doctor', 'Attempt write with 1MB base64 string', 'size > 960000', 'PERMISSION_DENIED returned by Firestore', 'Medium'],
    ['Firestore rules deny updates on immutable /sessions and /analyses history logs', 'Existing session/analysis doc', 'Attempt update on /sessions/{id}', 'allow update: if false', 'PERMISSION_DENIED returned by Firestore', 'High'],
    ['Firestore rules deny access to any root-level collection outside /users/{uid}', 'Verified doctor', 'Attempt read/write on /patients or /admin', 'Default deny catch-all', 'PERMISSION_DENIED returned by Firestore', 'Critical'],
    ['Storage rules deny uploads > 10 MB or non-image content types', 'Verified doctor', 'Attempt upload of 12MB .txt file', 'size < 10MB && image/*', 'Storage rules deny upload', 'High'],
    ['Offline reads serve cached patients and queued writes sync on reconnect', 'App offline after login', 'View patients, add patient, reconnect', 'IndexedDB/SQLite cache', 'Cached list visible offline; queued patient syncs when back online', 'High'],
  ];
  for (const ss of settingsSecurityCases) {
    add('Settings & Security', 'SettingsScreen / Rules', ss[0], ss[1], ss[2], ss[3], ss[4], ss[5], 'Manual / Rules / Auth');
  }

  return cases;
}

module.exports = { buildTestCatalog };
