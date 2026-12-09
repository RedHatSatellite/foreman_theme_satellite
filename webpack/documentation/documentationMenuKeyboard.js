// PatternFly 6 menus are portaled to the document, so a key event on the
// toggle is not inside the menu. Hidden documentation items still take the
// first focus unless we move it first.
const navigationKeys = ['ArrowDown', 'ArrowUp', 'Home', 'End'];
const openingKeys = [...navigationKeys, 'Enter', ' '];
const menuSelector = '.pf-v6-c-menu';
const itemSelector = '[role="menuitem"]';

const isVisible = node => {
  const { defaultView } = node.ownerDocument;
  for (let ancestor = node; ancestor; ancestor = ancestor.parentElement) {
    const style = defaultView.getComputedStyle(ancestor);
    if (
      ancestor.hidden ||
      style.display === 'none' ||
      style.visibility === 'hidden'
    ) {
      return false;
    }
  }
  return true;
};

const itemIsDocumentation = (item, isDocumentationControl) => {
  if (isDocumentationControl(item)) return true;
  const row = item.closest('.pf-v6-c-menu__list-item');
  if (!row) return false;
  if (isDocumentationControl(row)) return true;
  return [...row.querySelectorAll('[data-ouia-component-id]')].some(
    isDocumentationControl
  );
};

export default function installMenuKeyboard(doc, isDocumentationControl) {
  const frames = new Set();
  const isDocItem = item => itemIsDocumentation(item, isDocumentationControl);

  const findMenu = target => {
    const owned = target.closest(menuSelector);
    if (owned) return owned;
    const toggle = target.closest('[aria-expanded="true"]');
    if (!toggle) return null;
    return (
      [...target.ownerDocument.querySelectorAll(menuSelector)].find(menu => {
        if (!isVisible(menu)) return false;
        return [...menu.querySelectorAll(itemSelector)].some(isDocItem);
      }) || null
    );
  };

  const navigate = (menu, key, current, toggle) => {
    if (!menu || !isVisible(menu)) return false;
    const items = [...menu.querySelectorAll(itemSelector)];
    if (!items.some(isDocItem)) return false;
    const available = items.filter(
      item =>
        !isDocItem(item) &&
        !item.hasAttribute('disabled') &&
        item.getAttribute('aria-disabled') !== 'true' &&
        isVisible(item)
    );
    const lastIndex = available.length - 1;
    const currentIndex = available.indexOf(current);
    let nextIndex = 0;
    if (key === 'End' || (key === 'ArrowUp' && currentIndex <= 0)) {
      nextIndex = lastIndex;
    } else if (key === 'ArrowUp') {
      nextIndex = currentIndex - 1;
    } else if (key === 'ArrowDown' && currentIndex >= 0) {
      nextIndex = (currentIndex + 1) % available.length;
    }
    const target =
      available[nextIndex] ||
      toggle ||
      menu.ownerDocument.querySelector('[aria-expanded="true"]');
    if (target) target.focus();
    return true;
  };

  const handleEvent = event => {
    const menu = findMenu(event.target);
    const toggle = event.target.closest('[aria-expanded]');
    const key = event.type === 'click' ? 'Enter' : event.key;
    if (event.type === 'keydown' && navigationKeys.includes(key) && menu) {
      const current = event.target.closest(itemSelector);
      if (navigate(menu, key, current, toggle)) {
        event.preventDefault();
        event.stopImmediatePropagation();
        return;
      }
    }
    if (!toggle || !openingKeys.includes(key)) return;
    // Let React open the menu and PatternFly finish its initial focus first.
    // This also handles menus whose first item is hidden documentation.
    const frame = doc.defaultView.requestAnimationFrame(() => {
      frames.delete(frame);
      if (
        toggle.isConnected &&
        toggle.getAttribute('aria-expanded') === 'true'
      ) {
        const opened = findMenu(toggle);
        if (opened) navigate(opened, key, null, toggle);
      }
    });
    frames.add(frame);
  };

  doc.addEventListener('keydown', handleEvent, true);
  doc.addEventListener('click', handleEvent, true);
  return () => {
    doc.removeEventListener('keydown', handleEvent, true);
    doc.removeEventListener('click', handleEvent, true);
    frames.forEach(frame => doc.defaultView.cancelAnimationFrame(frame));
  };
}
