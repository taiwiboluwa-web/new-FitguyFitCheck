(function () {
  const ua = navigator.userAgent || "";
  const isIOS = /iPhone|iPad|iPod/i.test(ua) && !window.MSStream;
  const isSafari = isIOS || (/Safari/i.test(ua) && !/Chrome|Chromium|CriOS|Edg/i.test(ua));
  const isStandalone =
    window.matchMedia("(display-mode: standalone)").matches ||
    window.navigator.standalone === true;

  if (
    isStandalone ||
    localStorage.getItem("fitcheck-install-dismissed") === "1"
  ) return;

  let deferredPrompt = null;
  let promptShown = false;

  function showInstallPrompt() {
    if (promptShown || isStandalone) return;
    promptShown = true;

    const overlay = document.createElement("div");
    overlay.setAttribute("role", "presentation");
    Object.assign(overlay.style, {
      position: "fixed",
      inset: "0",
      zIndex: "2147483001",
      background: "rgba(10,5,18,.62)",
      backdropFilter: "blur(8px)",
      WebkitBackdropFilter: "blur(8px)",
      display: "grid",
      placeItems: "center",
      padding: "22px",
      font: "15px/1.5 system-ui,sans-serif"
    });

    const panel = document.createElement("section");
    panel.setAttribute("role", "dialog");
    panel.setAttribute("aria-modal", "true");
    panel.setAttribute("aria-labelledby", "fitcheck-install-title");
    Object.assign(panel.style, {
      width: "min(100%, 390px)",
      boxSizing: "border-box",
      borderRadius: "24px",
      padding: "26px",
      background: "#fff",
      color: "#21152d",
      boxShadow: "0 22px 70px rgba(0,0,0,.32)"
    });

    const mark = document.createElement("div");
    mark.textContent = "FITCHECK";
    Object.assign(mark.style, {
      display: "inline-flex",
      alignItems: "center",
      justifyContent: "center",
      padding: "7px 11px",
      borderRadius: "999px",
      background: "#f1e9fa",
      color: "#351064",
      font: "700 11px system-ui,sans-serif",
      letterSpacing: "1.4px",
      marginBottom: "16px"
    });

    const title = document.createElement("h2");
    title.id = "fitcheck-install-title";
    title.textContent = "Take FitCheck with you";
    Object.assign(title.style, {
      margin: "0 0 8px",
      fontSize: "23px",
      lineHeight: "1.2",
      letterSpacing: "-.5px"
    });

    const copy = document.createElement("p");
    copy.textContent = "Install FitCheck for a faster, app-like experience right from your home screen.";
    Object.assign(copy.style, {
      margin: "0 0 20px",
      color: "#62586b",
      lineHeight: "1.55"
    });

    const install = document.createElement("button");
    install.type = "button";
    install.textContent = isIOS || isSafari ? "Show me how" : "Install app";
    Object.assign(install.style, {
      width: "100%",
      minHeight: "48px",
      border: "0",
      borderRadius: "14px",
      padding: "12px 18px",
      background: "#351064",
      color: "#fff",
      font: "600 15px system-ui,sans-serif",
      cursor: "pointer"
    });

    const later = document.createElement("button");
    later.type = "button";
    later.textContent = "Maybe later";
    Object.assign(later.style, {
      width: "100%",
      minHeight: "44px",
      marginTop: "8px",
      border: "0",
      borderRadius: "12px",
      padding: "10px 16px",
      background: "transparent",
      color: "#6b6074",
      font: "600 14px system-ui,sans-serif",
      cursor: "pointer"
    });

    function close(rememberChoice) {
      if (rememberChoice) {
        localStorage.setItem("fitcheck-install-dismissed", "1");
      }
      overlay.remove();
    }

    install.addEventListener("click", async function () {
      if (deferredPrompt) {
        const promptEvent = deferredPrompt;
        deferredPrompt = null;
        await promptEvent.prompt();
        const choice = await promptEvent.userChoice;
        if (choice && choice.outcome === "accepted") {
          close(true);
        } else {
          close(false);
        }
        return;
      }

      const instructions = document.createElement("p");
      instructions.textContent = isIOS || isSafari
        ? "In Safari, tap Share, choose Add to Home Screen, then tap Add."
        : "Open your browser menu and choose Install app or Add to Home Screen.";
      Object.assign(instructions.style, {
        margin: "14px 0 0",
        padding: "12px",
        borderRadius: "12px",
        background: "#f6f2fa",
        color: "#51445f",
        fontSize: "13px"
      });
      if (!panel.contains(instructions)) panel.insertBefore(instructions, later);
      install.textContent = "Got it";
      install.onclick = function () { close(false); };
    });

    later.addEventListener("click", function () {
      close(true);
    });
    overlay.addEventListener("click", function (event) {
      if (event.target === overlay) close(true);
    });

    panel.append(mark, title, copy, install, later);
    overlay.append(panel);
    document.body.append(overlay);
    install.focus();
  }

  window.addEventListener("beforeinstallprompt", function (event) {
    event.preventDefault();
    deferredPrompt = event;
  });

  window.addEventListener("appinstalled", function () {
    localStorage.setItem("fitcheck-install-dismissed", "1");
    const openDialog = document.querySelector('[role="dialog"][aria-labelledby="fitcheck-install-title"]');
    if (openDialog && openDialog.parentElement) openDialog.parentElement.remove();
  });

  window.addEventListener("DOMContentLoaded", function () {
    window.setTimeout(showInstallPrompt, 1200);
  });
})();