const form = document.querySelector("#deletion-form");
const fields = document.querySelector("#fields");
const email = document.querySelector("#email");
const password = document.querySelector("#password");
const consent = document.querySelector("#consent");
const status = document.querySelector("#status");

let auth;
let authSdk;
let busy = false;
let complete = false;

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!auth || busy || complete || !consent.checked || !form.reportValidity()) return;

  busy = true;
  fields.disabled = true;
  form.setAttribute("aria-busy", "true");
  status.textContent = "Verifying your account…";
  try {
    const signIn = authSdk.signInWithEmailAndPassword(auth, email.value.trim(), password.value);
    password.value = "";
    const { user } = await signIn;
    const token = await user.getIdToken(true);
    status.textContent = "Deleting your account…";
    const response = await fetch("/api/account-deletion", {
      method: "POST",
      headers: { Authorization: `Bearer ${token}` },
      credentials: "omit",
      redirect: "error",
      cache: "no-store",
    });
    if (response.status !== 200) throw Error("Deletion not confirmed");
    complete = true;
    form.reset();
    form.hidden = true;
    status.textContent = "Your Craft My CV account and cloud data were deleted.";
  } catch (_) {
    status.textContent = "Deletion was not confirmed. Check your sign-in details and try again.";
    consent.checked = false;
  } finally {
    password.value = "";
    try { await authSdk.signOut(auth); } catch (_) { /* The session was in-memory only. */ }
    busy = false;
    fields.disabled = complete;
    form.removeAttribute("aria-busy");
  }
});

try {
  const [config, appSdk, sdk] = await Promise.all([
    fetch("/__/firebase/init.json", { cache: "no-store", redirect: "error" }).then((response) => {
      if (!response.ok) throw Error("Configuration unavailable");
      return response.json();
    }),
    import("https://www.gstatic.com/firebasejs/12.5.0/firebase-app.js"),
    import("https://www.gstatic.com/firebasejs/12.5.0/firebase-auth.js"),
  ]);
  if (!config.apiKey || !config.projectId) throw Error("Configuration unavailable");
  authSdk = sdk;
  auth = sdk.initializeAuth(appSdk.initializeApp(config), { persistence: sdk.inMemoryPersistence });
  fields.disabled = false;
  status.textContent = "";
} catch (_) {
  status.textContent = "Secure sign-in is unavailable right now. Please try again later.";
}
