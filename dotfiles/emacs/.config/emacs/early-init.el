;;; early-init.el --- läuft bevor das erste Fenster gezeichnet wird -*- lexical-binding: t -*-
;; UI-Ballast weg, bevor er überhaupt sichtbar wird (kein Flackern).
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(setq inhibit-startup-screen t
      initial-scratch-message nil)
;;; early-init.el ends here
