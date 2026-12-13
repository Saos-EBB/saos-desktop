;;; saos-files.el --- Dateien und Dired -*- lexical-binding: t -*-
;; Backups/Autosaves nicht neben die Dateien kippen.
(let ((dir (expand-file-name "backups/" user-emacs-directory)))
  (make-directory dir t)
  (setq backup-directory-alist `(("." . ,dir))
        auto-save-file-name-transforms `((".*" ,dir t))))

;; Dired: Ordner zuerst, lesbare Größen, beim Öffnen von Ordnern kein Buffer-Müll.
(setq dired-listing-switches "-alh --group-directories-first"
      dired-kill-when-opening-new-dired-buffer t)

(global-auto-revert-mode 1) ; Datei extern geändert (z. B. durch Claude Code) -> neu laden

(provide 'saos-files)
;;; saos-files.el ends here
