(function () {
  const ua = navigator.userAgent || "";
  const isIOS = /iPhone|iPad|iPod/i.test(ua) && !window.MSStream;
  const isStandalone = window.matchMedia("(display-mode: standalone)").matches || window.navigator.standalone === true;
  if (isStandalone || localStorage.getItem("fitcheck-install-dismissed") === "1") return;

  let deferredPrompt = null;
  const button = document.createElement("button");
  button.type = "button";
  button.textContent = "Install FitCheck";
  button.setAttribute("aria-label", "Install FitCheck app");
  Object.assign(button.style, {
    position: "fixed", right: "18px", bottom: "18px", zIndex: "2147483000",
    border: "1px solid rgba(255,255,255,.24)", borderRadius: "999px",
    padding: "13px 19px", background: "#351064", color: "#fff",
    boxShadow: "0 8px 28px rgba(20,5,40,.28)", font: "600 14px system-ui,sans-serif",
    cursor: "pointer", minHeight: "48px"
  });

  const showGuide = () => {
    const overlay = document.createElement("div");
    Object.assign(overlay.style, {
      position: "fixed", inset: "0", zIndex: "2147483001", background: "rgba(10,5,18,.62)",
      display: "grid", placeItems: "center", padding: "22px", font: "15px/1.5 system-ui,sans-serif"
    });
    const panel = document.createElement("section");
    Object.assign(panel.style, {
      width: "min(100%, 390px)", boxSizing: "border-box", borderRadius: "22px",
      padding: "24px", background: "#fff", color: "#21152d", boxShadow: "0 18px 60px rgba(0,0,0,.28)"
    });
    const title = document.createElement("h2");
    title.textContent = "Add FitCheck to your device";
    title.style.margin = "0 0 12px";
    const copy = document.createElement("p");
    copy.textContent = isIOS
      ? "In Safari, tap Share, choose Add to Home Screen, turn on Open as Web App, then tap Add."
      : "Open your browser menu and choose Install app or Add to Home Screen. In Chrome, you may also see an install icon in the address bar.";
    const close = document.createElement("button");
    close.textContent = "Got it";
    Object.assign(close.style, { marginTop: "10px", padding: "12px 18px", border: "0", borderRadius: "12px", background: "#351064", color: "#fff", fontWeight: "600", minHeight: "44px" });
    close.addEventListener("click", () => overlay.remove());
    panel.append(title, copy, close);
    overlay.append(panel);
    overlay.addEventListener("click", e => { if (e.target === overlay) overlay.remove(); });
    document.body.append(overlay);
  };

  button.addEventListener("click", async () => {
    if (deferredPrompt) {
      deferredPrompt.prompt();
      await deferredPrompt.userChoice;
      deferredPrompt = null;
      button.remove();
    } else {
      showGuide();
    }
  });
  window.addEventListener("beforeinstallprompt", event => {
    event.preventDefault();
    deferredPrompt = event;
  });
  window.addEventListener("appinstalled", () => button.remove());
  window.addEventListener("DOMContentLoaded", () => document.body.append(button));
})();