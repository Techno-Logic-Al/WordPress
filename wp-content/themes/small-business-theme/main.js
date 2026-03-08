(() => {
  const header = document.querySelector(".site-header");
  const toggle = document.querySelector(".nav-toggle");
  const menu = document.getElementById("primary-menu");

  if (!header || !toggle || !menu) return;

  toggle.addEventListener("click", () => {
    const isOpen = toggle.getAttribute("aria-expanded") === "true";
    toggle.setAttribute("aria-expanded", String(!isOpen));
    header.classList.toggle("is-menu-open", !isOpen);
  });
})();

(() => {
  const header = document.querySelector(".site-header");

  if (!header) return;

  let lastScrollY = window.scrollY;
  let ticking = false;

  const syncHeaderVisibility = () => {
    const currentScrollY = window.scrollY;
    const delta = currentScrollY - lastScrollY;

    if (header.classList.contains("is-menu-open") || currentScrollY <= 12) {
      header.classList.remove("is-hidden");
    } else if (delta > 4 && currentScrollY > 120) {
      header.classList.add("is-hidden");
    } else if (delta < -4) {
      header.classList.remove("is-hidden");
    }

    lastScrollY = currentScrollY;
    ticking = false;
  };

  window.addEventListener(
    "scroll",
    () => {
      if (ticking) return;
      ticking = true;
      window.requestAnimationFrame(syncHeaderVisibility);
    },
    { passive: true }
  );
})();

(() => {
  const hero = document.querySelector(".tl-hero-video");
  const heroVideo = hero?.querySelector(".tl-hero-video__media");

  if (!hero || !heroVideo) return;

  const controls =
    hero.querySelector(".tl-hero-video__controls") ||
    (() => {
      const element = document.createElement("div");
      element.className = "tl-hero-video__controls";
      hero.append(element);
      return element;
    })();

  let soundToggle = hero.querySelector(".tl-hero-video__sound");
  if (!soundToggle) {
    soundToggle = document.createElement("button");
    soundToggle.type = "button";
    soundToggle.className = "tl-hero-video__sound";
    controls.append(soundToggle);
  } else if (soundToggle.parentElement !== controls) {
    controls.append(soundToggle);
  }

  let playToggle = hero.querySelector(".tl-hero-video__play");
  if (!playToggle) {
    playToggle = document.createElement("button");
    playToggle.type = "button";
    playToggle.className = "tl-hero-video__play";
    controls.append(playToggle);
  } else if (playToggle.parentElement !== controls) {
    controls.append(playToggle);
  }

  soundToggle.classList.remove("is-hidden");

  const updateSoundToggle = () => {
    const muted = heroVideo.muted;
    soundToggle.setAttribute("aria-pressed", String(!muted));
    soundToggle.setAttribute("aria-label", muted ? "Unmute video" : "Mute video");
    soundToggle.textContent = muted ? "🔇" : "🔊";
  };

  const updatePlayToggle = () => {
    const paused = heroVideo.paused;
    playToggle.setAttribute("aria-pressed", String(!paused));
    playToggle.setAttribute("aria-label", paused ? "Play video" : "Pause video");
    playToggle.textContent = paused ? "▶" : "⏸";
  };

  const updateControls = () => {
    updateSoundToggle();
    updatePlayToggle();
  };

  const tryPlayWithSound = () => {
    heroVideo.muted = false;
    const playAttempt = heroVideo.play();

    if (!playAttempt || typeof playAttempt.catch !== "function") {
      updateControls();
      return;
    }

    playAttempt.catch(() => {
      heroVideo.muted = true;
      const mutedAttempt = heroVideo.play();
      if (mutedAttempt && typeof mutedAttempt.catch === "function") {
        mutedAttempt.catch(() => {});
      }
      updateControls();
    });
  };

  const enableSoundOnFirstInteraction = () => {
    if (!heroVideo.muted) return;
    heroVideo.muted = false;
    heroVideo.play().catch(() => {
      heroVideo.muted = true;
    });
    updateControls();
  };

  soundToggle.addEventListener("click", () => {
    heroVideo.muted = !heroVideo.muted;
    if (heroVideo.paused) {
      heroVideo.play().catch(() => {});
    }
    updateSoundToggle();
  });

  playToggle.addEventListener("click", () => {
    if (heroVideo.paused) {
      heroVideo.play().catch(() => {});
    } else {
      heroVideo.pause();
    }
    updatePlayToggle();
  });

  heroVideo.addEventListener("play", updatePlayToggle);
  heroVideo.addEventListener("pause", updatePlayToggle);
  heroVideo.addEventListener("volumechange", updateSoundToggle);

  if (heroVideo.readyState < 1) {
    heroVideo.addEventListener("loadedmetadata", updateControls, { once: true });
  }

  document.addEventListener("pointerdown", enableSoundOnFirstInteraction, { once: true });
  document.addEventListener("keydown", enableSoundOnFirstInteraction, { once: true });

  tryPlayWithSound();
  updateControls();
})();

(() => {
  const body = document.body;
  if (!body) return;

  const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  body.classList.add("fx-ready");

  const revealSelectors = [
    ".site-main .tl-hero-video",
    ".site-main .tl-section",
    ".site-main .tl-band",
    ".site-main .tl-kicker",
    ".site-main .tl-heading",
    ".site-main .tl-subheading",
    ".site-main .tl-lead",
    ".site-main .tl-muted",
    ".site-main .tl-cta-row",
    ".site-main .project-filters",
    ".site-main .project-filters__list > li",
    ".site-main .projects-grid > *",
    ".site-main .project-card",
    ".site-main .tl-card",
    ".site-main .tl-service-grid > *",
    ".site-main .tl-service-card",
    ".site-main .tl-contact-panel",
    ".site-main .tl-contact-list > li",
    ".site-main .tl-social-list > li",
    ".site-main .tl-stat",
    ".site-main .tl-timeline > li",
    ".site-main .tl-about-portrait",
    ".site-main .wpcf7 form > p",
  ];

  const revealTargets = Array.from(
    new Set(
      revealSelectors.flatMap((selector) =>
        Array.from(document.querySelectorAll(selector))
      )
    )
  ).filter((element) => element instanceof HTMLElement);

  const orderedRevealTargets = revealTargets
    .slice()
    .sort(
      (first, second) =>
        first.getBoundingClientRect().top +
        window.scrollY -
        (second.getBoundingClientRect().top + window.scrollY)
    );

  let previousTop = Number.NEGATIVE_INFINITY;
  let clusterIndex = 0;

  orderedRevealTargets.forEach((element) => {
    const elementTop = element.getBoundingClientRect().top + window.scrollY;
    if (Math.abs(elementTop - previousTop) > 96) {
      clusterIndex = 0;
    } else {
      clusterIndex += 1;
    }

    element.classList.add("is-revealable");
    const revealDelay = Math.min(clusterIndex * 80, 360);
    element.style.setProperty("--reveal-delay", `${revealDelay}ms`);
    previousTop = elementTop;
  });

  if (prefersReducedMotion || !("IntersectionObserver" in window)) {
    orderedRevealTargets.forEach((element) => element.classList.add("is-revealed"));
  } else {
    const initialRevealTargets = orderedRevealTargets.filter((element) => {
      const rect = element.getBoundingClientRect();
      return rect.bottom > 0 && rect.top < window.innerHeight * 0.88;
    });

    initialRevealTargets.forEach((element, index) => {
      window.setTimeout(() => {
        element.classList.add("is-revealed");
      }, index * 95);
    });

    const initialRevealSet = new Set(initialRevealTargets);

    const revealObserver = new IntersectionObserver(
      (entries, observer) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add("is-revealed");
          observer.unobserve(entry.target);
        });
      },
      {
        threshold: 0.12,
        rootMargin: "0px 0px -10% 0px",
      }
    );

    orderedRevealTargets
      .filter((element) => !initialRevealSet.has(element))
      .forEach((element) => revealObserver.observe(element));
  }

  if (prefersReducedMotion) return;

  const randomBetween = (min, max) => Math.random() * (max - min) + min;
  const orbPalette = [
    "rgba(41, 174, 223, 0.28)",
    "rgba(224, 149, 29, 0.29)",
    "rgba(120, 156, 255, 0.2)",
  ];

  const orbField = document.createElement("div");
  orbField.className = "fx-orb-field";

  for (let index = 0; index < 6; index += 1) {
    const orb = document.createElement("span");
    orb.className = "fx-orb";
    orb.style.setProperty("--orb-left", `${randomBetween(6, 94).toFixed(2)}%`);
    orb.style.setProperty("--orb-top", `${randomBetween(8, 92).toFixed(2)}%`);
    orb.style.setProperty("--orb-size", `${randomBetween(180, 380).toFixed(0)}px`);
    orb.style.setProperty("--orb-color", orbPalette[index % orbPalette.length]);
    orb.style.setProperty("--orb-duration", `${randomBetween(14, 24).toFixed(1)}s`);
    orb.style.animationDelay = `${randomBetween(-10, 0).toFixed(1)}s`;
    orbField.append(orb);
  }

  body.append(orbField);

  const tiltTargets = document.querySelectorAll(
    ".tl-card, .tl-service-card, .project-card, .tl-contact-panel, .tl-stat"
  );

  tiltTargets.forEach((card, index) => {
    if (!(card instanceof HTMLElement)) return;
    card.classList.add("fx-tilt", "fx-float");
    card.style.setProperty("--float-duration", `${randomBetween(7, 11).toFixed(2)}s`);
    card.style.setProperty("--float-delay", `${(-index * 0.45).toFixed(2)}s`);

    let rafId = 0;
    let pendingEvent = null;

    const paintTilt = () => {
      rafId = 0;
      if (!pendingEvent) return;

      const rect = card.getBoundingClientRect();
      const x = (pendingEvent.clientX - rect.left) / rect.width;
      const y = (pendingEvent.clientY - rect.top) / rect.height;

      const tiltY = (x - 0.5) * 14;
      const tiltX = (0.5 - y) * 12;

      card.style.setProperty("--tilt-y", `${tiltY.toFixed(2)}deg`);
      card.style.setProperty("--tilt-x", `${tiltX.toFixed(2)}deg`);
      card.style.setProperty("--glow-x", `${(x * 100).toFixed(1)}%`);
      card.style.setProperty("--glow-y", `${(y * 100).toFixed(1)}%`);
      card.classList.add("is-tilting");
    };

    card.addEventListener("pointermove", (event) => {
      pendingEvent = event;
      if (rafId) return;
      rafId = window.requestAnimationFrame(paintTilt);
    });

    card.addEventListener("pointerleave", () => {
      pendingEvent = null;
      if (rafId) {
        window.cancelAnimationFrame(rafId);
        rafId = 0;
      }
      card.classList.remove("is-tilting");
      card.style.removeProperty("--tilt-y");
      card.style.removeProperty("--tilt-x");
      card.style.removeProperty("--glow-x");
      card.style.removeProperty("--glow-y");
    });
  });
})();
