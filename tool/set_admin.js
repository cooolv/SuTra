const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(process.env.KEY)) });
(async () => {
  const user = await admin.auth().getUserByEmail(process.env.EMAIL);
  await admin.auth().setCustomUserClaims(user.uid, { admin: true });
  console.log('done');
})().catch((e) => { console.error(e.message); process.exit(1); });
