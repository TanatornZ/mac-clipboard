const preview = document.querySelector(".preview");
const search = preview.querySelector("#clip-search");
const clearSearch = preview.querySelector(".clear-search");
const searchStatus = preview.querySelector("#search-status");
const emptyState = preview.querySelector(".empty-state");
const copyStatus = preview.querySelector("#copy-status");
const manualCopy = preview.querySelector(".manual-copy");
const manualClip = manualCopy.querySelector("textarea");
const pinnedList = preview.querySelector("#pinned-clips");
const recentList = preview.querySelector("#recent-clips");
const groups = [pinnedList.closest(".history-group"), recentList.closest(".history-group")];
const clips = Array.from(preview.querySelectorAll(".clip"))
  .sort((first, second) => Number(first.dataset.recency) - Number(second.dataset.recency));

let latestCopyAttempt = 0;

function filterClips() {
  const query = search.value.trim().toLocaleLowerCase();
  let matches = 0;

  for (const clip of clips) {
    const text = clip.querySelector(".clip-text").textContent;
    const matchesQuery = text.toLocaleLowerCase().includes(query);
    clip.hidden = !matchesQuery;
    matches += Number(matchesQuery);
  }

  for (const group of groups) {
    group.hidden = !group.querySelector(".clip:not([hidden])");
  }

  clearSearch.hidden = search.value.length === 0;
  emptyState.hidden = matches > 0;
  const announcement = matches === 1 ? "1 matching clip" : `${matches} matching clips`;
  if (announcement !== searchStatus.textContent) {
    searchStatus.textContent = announcement;
  }
}

function resetSearch() {
  search.value = "";
  search.focus();
  filterClips();
}

function togglePin(clip, button, index) {
  const pin = button.getAttribute("aria-pressed") === "false";
  const target = pin ? pinnedList : recentList;
  const nextClip = clips.slice(index + 1).find((candidate) => candidate.parentElement === target);
  const restoreFocus = document.activeElement === button;

  button.setAttribute("aria-pressed", String(pin));
  button.title = pin ? "Unpin clip" : "Pin clip";
  target.insertBefore(clip, nextClip ?? null);
  filterClips();

  if (restoreFocus) {
    button.focus({ preventScroll: true });
  }
}

async function copyClip(text) {
  const attempt = ++latestCopyAttempt;
  manualCopy.hidden = true;

  try {
    await navigator.clipboard.writeText(text);
  } catch {
    if (attempt === latestCopyAttempt) {
      copyStatus.textContent = "Couldn’t copy automatically. Copy the selected text.";
      manualClip.value = text;
      manualCopy.hidden = false;
      manualClip.focus();
      manualClip.select();
    }
    return;
  }

  if (attempt === latestCopyAttempt) {
    copyStatus.textContent = "Copied to clipboard.";
  }
}

search.addEventListener("input", filterClips);
search.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && search.value) {
    event.preventDefault();
    resetSearch();
  }
});
clearSearch.addEventListener("click", resetSearch);

for (const [index, clip] of clips.entries()) {
  const copyButton = clip.querySelector(".clip-copy");
  const pinButton = clip.querySelector(".clip-pin");
  const text = clip.querySelector(".clip-text").textContent;

  copyButton.addEventListener("click", () => copyClip(text));
  pinButton.addEventListener("click", () => togglePin(clip, pinButton, index));
  copyButton.disabled = false;
  pinButton.disabled = false;
}

search.disabled = false;
copyStatus.textContent = "Select a clip to copy it.";
