(() => {
  const VIDEO_URL = "https://d2ol7oe51mr4n9.cloudfront.net/user_3JzfbdPIeUTowczyvQ3nO1PFLBk/bdca1a41-5c2e-4fbc-bf3d-55c611a7b51a.mp4";
  const start = () => {
    if (!document.body || document.getElementById("fitcheck-launch-intro")) return;
    const layer = document.createElement("div");
    layer.id = "fitcheck-launch-intro";
    layer.setAttribute("role", "status");
    layer.setAttribute("aria-label", "FitCheck is opening");
    Object.assign(layer.style, {
      position: "fixed", inset: "0", zIndex: "2147483646",
      display: "grid", placeItems: "center", overflow: "hidden",
      background: "#ffffff", opacity: "1",
      transition: "opacity 460ms ease"
    });

    const video = document.createElement("video");
    video.src = VIDEO_URL;
    video.autoplay = true;
    video.muted = true;
    video.defaultMuted = true;
    video.volume = 0;
    video.playsInline = true;
    video.setAttribute("muted", "");
    video.setAttribute("autoplay", "");
    video.setAttribute("playsinline", "");
    video.setAttribute("webkit-playsinline", "");
    video.setAttribute("preload", "auto");
    video.disablePictureInPicture = true;
    video.controls = false;
    Object.assign(video.style, {
      display: "block", width: "100%", height: "100%",
      objectFit: "contain", background: "#ffffff"
    });

    const skip = document.createElement("button");
    skip.type = "button";
    skip.textContent = "Skip";
    skip.setAttribute("aria-label", "Skip FitCheck intro");
    Object.assign(skip.style, {
      position: "absolute", top: "max(18px, env(safe-area-inset-top))",
      right: "max(18px, env(safe-area-inset-right))",
      padding: "10px 16px", border: "1px solid rgba(53,16,100,.16)",
      borderRadius: "999px", background: "rgba(255,255,255,.88)",
      color: "#351064", font: "600 13px system-ui,sans-serif",
      letterSpacing: ".02em", cursor: "pointer", minHeight: "42px",
      opacity: "0", transition: "opacity 180ms ease"
    });

    let closed = false;
    const close = () => {
      if (closed) return;
      closed = true;
      video.pause();
      layer.style.opacity = "0";
      window.setTimeout(() => layer.remove(), 480);
    };
    skip.addEventListener("click", close);
    video.addEventListener("ended", close, { once: true });
    video.addEventListener("error", close, { once: true });
    window.setTimeout(() => { if (!closed) skip.style.opacity = "1"; }, 1100);
    window.setTimeout(() => { if (!closed && video.readyState < 2) close(); }, 9000);
    layer.append(video, skip);
    document.body.append(layer);

    const play = video.play();
    if (play && typeof play.catch === "function") {
      play.catch(() => close());
    }
  };

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start, { once: true });
  } else {
    start();
  }
})();