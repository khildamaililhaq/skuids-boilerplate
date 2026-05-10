// app/javascript/controllers/inline_toggle_controller.js
import { Controller } from '@hotwired/stimulus';

export default class extends Controller {
  static targets = ['input', 'badge', 'icon', 'text'];
  static values = {
    patchPath: String,
    recordId: { type: Number },
    attributeName: String,
    canUpdate: { type: Boolean, default: true },
    paramKey: String
  };

  connect() {
    if (!this.hasInputTarget) return;

    this.originalValue = this.inputTarget.checked;
    this.updateBadgeUI(this.originalValue);

    if (!this.canUpdateValue) {
      this.inputTarget.disabled = true;
    }
  }

  async change(event) {
    if (!this.patchPathValue || !this.attributeNameValue || !this.paramKeyValue) {
      event.preventDefault();
      this.inputTarget.checked = this.originalValue;
      this.updateBadgeUI(this.originalValue);
      this.showToast('error', 'Inline toggle is not configured correctly');
      return;
    }

    // If user doesn't have permission, don't process
    if (!this.canUpdateValue) {
      event.preventDefault();
      this.showToast('error', 'Not authorized to update this field');
      return;
    }

    // Disable input during request (prevent double-clicks)
    const wasDisabled = this.inputTarget.disabled;
    this.inputTarget.disabled = true;

    const newValue = this.inputTarget.checked;
    this.updateBadgeUI(newValue);

    try {
      const response = await fetch(this.patchPathValue, {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken(),
          'Accept': 'application/json'
        },
        body: JSON.stringify({
          [this.paramKeyValue]: {
            [this.attributeNameValue]: newValue
          }
        })
      });

      if (!response.ok) {
        // Handle different error codes
        if (response.status === 403) {
          throw new Error('You do not have permission to update this field');
        } else if (response.status === 409) {
          throw new Error('Record was modified by another user. Please refresh the page.');
        } else if (response.status === 422) {
          const data = await response.json().catch(() => ({}));
          const message = data.message || data.errors?.[0] || 'Validation failed';
          throw new Error(message);
        } else {
          throw new Error(`Update failed with status ${response.status}`);
        }
      }

      const data = await response.json().catch(() => ({}));
      const confirmedValue = typeof data.value === 'boolean' ? data.value : newValue;
      this.inputTarget.checked = confirmedValue;
      this.updateBadgeUI(confirmedValue);

      this.showToast('success', data.message || 'Updated successfully');

      // Keep the optimistic value
      this.originalValue = confirmedValue;
    } catch (error) {
      // Rollback to original value on error
      this.inputTarget.checked = this.originalValue;
      this.updateBadgeUI(this.originalValue);
      this.showToast('error', error.message || 'Failed to update');
    } finally {
      // Re-enable input
      this.inputTarget.disabled = wasDisabled;
    }
  }

  updateBadgeUI(value) {
    if (this.hasBadgeTarget) {
      this.badgeTarget.classList.remove('bg-success', 'bg-secondary');
      this.badgeTarget.classList.add(value ? 'bg-success' : 'bg-secondary');
    }

    if (this.hasIconTarget) {
      this.iconTarget.classList.remove('fas', 'fa-check', 'fa-times');
      this.iconTarget.classList.add('fas', value ? 'fa-check' : 'fa-times');
    }

    if (this.hasTextTarget) {
      this.textTarget.textContent = value ? 'Yes' : 'No';
    }
  }

  getCSRFToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content || '';
  }

  showToast(type, message) {
    if (window.AppSnackbar && typeof window.AppSnackbar.show === 'function') {
      const level = type === 'error' ? 'danger' : type;
      window.AppSnackbar.show(level, message, 4500);
      return;
    }

    window.alert(message);
  }
}
