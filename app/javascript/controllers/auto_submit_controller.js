import { Controller } from "@hotwired/stimulus";

// Enhanced search controller with better UX
export default class extends Controller {
  static targets = ["spinner", "input"];
  static values = {
    delay: { type: Number, default: 500 },
    minChars: { type: Number, default: 0 },
  };

  connect() {
    console.log("[AutoSubmit] Enhanced search connected");
    this.timeout = null;
    this.isSearching = false;
    this.lastQuery = this.getCurrentQuery();
    this.restoreFocus();
  }

  disconnect() {
    this.clearTimeout();
  }

  // Submit immediately on Enter
  submit(event) {
    event.preventDefault();
    this.clearTimeout();
    this.storeFocus();
    this.performSubmit();
  }

  // Live search with debouncing
  search(event) {
    const currentQuery = this.getCurrentQuery();

    // Don't search if query hasn't changed
    if (currentQuery === this.lastQuery) {
      return;
    }

    // Check minimum characters
    if (this.minCharsValue > 0) {
      const inputValue = event.target.value || "";
      if (inputValue.length > 0 && inputValue.length < this.minCharsValue) {
        console.log(
          `[AutoSubmit] Waiting for ${this.minCharsValue} characters`,
        );
        return;
      }
    }

    this.clearTimeout();
    this.showLoading();

    this.timeout = setTimeout(() => {
      this.lastQuery = currentQuery;
      this.storeFocus();
      this.performSubmit();
    }, this.delayValue);
  }

  // Clear all search fields
  clear(event) {
    event.preventDefault();

    // Clear all inputs
    this.inputTargets.forEach((input) => {
      input.value = "";
    });

    // Also clear inputs without target
    const allInputs = this.element.querySelectorAll(
      'input[type="search"], input[type="text"], input[type="date"]',
    );
    allInputs.forEach((input) => {
      if (input.name.startsWith("q[")) {
        input.value = "";
      }
    });

    // Reset last query
    this.lastQuery = "";
    this.storeFocus(true);
    this.performSubmit();
  }

  // Focus first search input
  focus(event) {
    const firstInput = this.element.querySelector(
      'input[type="search"], input[type="text"]',
    );
    if (firstInput) {
      firstInput.focus();
    }
  }

  // Perform the actual form submission
  performSubmit() {
    if (this.isSearching) {
      console.log("[AutoSubmit] Already searching, skipping");
      return;
    }

    this.isSearching = true;
    console.log("[AutoSubmit] Submitting search");

    try {
      this.element.requestSubmit();
    } catch (error) {
      console.error("[AutoSubmit] Submit error:", error);
      this.element.submit();
    }

    // Reset after a delay to allow for quick consecutive searches
    setTimeout(() => {
      this.isSearching = false;
      this.hideLoading();
    }, 300);
  }

  // Show loading indicator
  showLoading() {
    if (this.hasSpinnerTarget) {
      this.spinnerTarget.classList.remove("d-none");
    }
    this.element.classList.add("searching");

    // Add loading cursor
    document.body.style.cursor = "wait";
  }

  // Hide loading indicator
  hideLoading() {
    if (this.hasSpinnerTarget) {
      this.spinnerTarget.classList.add("d-none");
    }
    this.element.classList.remove("searching");

    // Reset cursor
    document.body.style.cursor = "";
  }

  // Helper to get current query string
  getCurrentQuery() {
    const formData = new FormData(this.element);
    const params = new URLSearchParams(formData);
    return params.toString();
  }

  // Persist focused input name so it can be restored after Turbo frame renders
  storeFocus(forceFirst = false) {
    let target = document.activeElement;

    if (!target || !this.element.contains(target) || !target.name) {
      target = null;
    }

    if (forceFirst || !target) {
      target = this.element.querySelector(
        'input[type="search"], input[type="text"], input[type="date"]',
      );
    }

    if (target && target.name) {
      sessionStorage.setItem("crudSearchFocus", target.name);
    }
  }

  restoreFocus() {
    const focusName = sessionStorage.getItem("crudSearchFocus");
    if (!focusName) return;

    const focusSelector = `[name="${CSS.escape(focusName)}"]`;
    const focusTarget = this.element.querySelector(focusSelector);
    if (focusTarget) {
      focusTarget.focus({ preventScroll: true });
      const length = focusTarget.value?.length || 0;
      focusTarget.setSelectionRange(length, length);
    }
  }

  // Clear timeout helper
  clearTimeout() {
    if (this.timeout) {
      clearTimeout(this.timeout);
      this.timeout = null;
    }
  }
}
