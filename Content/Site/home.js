(() => {
  const duration = 25 * 60 * 1000;
  const stage = document.querySelector(".timer-stage");
  const display = stage.querySelector(".timer-value");
  const play = stage.querySelector(".timer-play");
  const resetButton = stage.querySelector(".timer-reset");
  const modes = [...stage.querySelectorAll("[data-mode]")];
  const swatches = [...document.querySelectorAll("[data-color]")];
  const status = document.querySelector("#timer-status");

  let mode = "down";
  let elapsed = 0;
  let elapsedAtStart = 0;
  let startedAt = null;
  let ticker;

  function stopTicker() {
    startedAt = null;
    window.clearInterval(ticker);
  }

  function setPlaying(playing) {
    play.setAttribute("aria-label", playing ? "Pause timer" : "Start timer");
    play.querySelector(".play-icon").toggleAttribute("hidden", playing);
    play.querySelector(".pause-icon").toggleAttribute("hidden", !playing);
  }

  function paintTimer(milliseconds) {
    const seconds = mode === "down"
      ? Math.ceil(Math.max(0, duration - milliseconds) / 1000)
      : Math.floor(milliseconds / 1000);
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor((seconds % 3600) / 60);
    const remainder = seconds % 60;
    const parts = hours ? [hours, minutes, remainder] : [minutes, remainder];
    const text = parts.map((part) => String(part).padStart(2, "0")).join(":");
    if (display.textContent === text) return;

    const words = [
      ...(hours ? [`${hours} hour${hours === 1 ? "" : "s"}`] : []),
      `${minutes} minute${minutes === 1 ? "" : "s"}`,
      `${remainder} second${remainder === 1 ? "" : "s"}`,
    ];
    display.textContent = text;
    display.setAttribute("aria-label", words.join(", "));
    display.classList.toggle("is-long", hours > 0);
  }

  function refresh() {
    if (startedAt === null) return;

    // Wall time includes device sleep. A backward clock adjustment cannot rewind the timer.
    elapsed = Math.max(elapsed, elapsedAtStart + Date.now() - startedAt);
    paintTimer(elapsed);
    if (mode === "down" && elapsed >= duration) {
      stopTicker();
      elapsed = duration;
      setPlaying(false);
      status.textContent = "Focus session complete.";
    }
  }

  function resetTimer(message) {
    stopTicker();
    elapsed = 0;
    setPlaying(false);
    paintTimer(elapsed);
    status.textContent = message;
  }

  play.addEventListener("click", () => {
    if (startedAt !== null) {
      refresh();
      if (startedAt === null) return;
      stopTicker();
      setPlaying(false);
      status.textContent = `Timer paused at ${display.getAttribute("aria-label")}.`;
      return;
    }

    if (mode === "down" && elapsed >= duration) elapsed = 0;
    elapsedAtStart = elapsed;
    startedAt = Date.now();
    setPlaying(true);
    paintTimer(elapsed);
    ticker = window.setInterval(refresh, 125);
    status.textContent = "Timer running.";
  });

  resetButton.addEventListener("click", () => resetTimer("Timer reset."));
  document.addEventListener("visibilitychange", refresh);

  modes.forEach((button) => {
    button.addEventListener("click", () => {
      if (mode === button.dataset.mode) return;

      mode = button.dataset.mode;
      modes.forEach((option) => option.setAttribute("aria-pressed", String(option === button)));
      resetTimer(`${button.textContent} selected. Timer reset.`);
    });
  });

  swatches.forEach((button) => {
    button.addEventListener("click", () => {
      stage.dataset.palette = button.dataset.color;
      swatches.forEach((option) => option.setAttribute("aria-pressed", String(option === button)));
    });
  });

  document.querySelector(".timer-mode").hidden = false;
  document.querySelector(".timer-actions").hidden = false;
  document.querySelector(".timer-caption").hidden = false;

  const film = document.querySelector("#solem-film");
  const filmPlay = document.querySelector(".film-play");
  const filmError = document.querySelector(".film-error");

  function showFilmError() {
    film.controls = true;
    film.tabIndex = 0;
    filmError.hidden = false;

    const hadFocus = document.activeElement === filmPlay;
    filmPlay.hidden = true;
    if (hadFocus) filmError.querySelector("a").focus();
  }

  film.controls = false;
  film.tabIndex = -1;
  filmPlay.hidden = false;

  filmPlay.addEventListener("click", async () => {
    try {
      await film.play();
      const hadFocus = document.activeElement === filmPlay;
      film.controls = true;
      film.tabIndex = 0;
      filmPlay.hidden = true;
      if (hadFocus) film.focus({ preventScroll: true });
    } catch {
      showFilmError();
    }
  });

  film.addEventListener("error", showFilmError);
})();
