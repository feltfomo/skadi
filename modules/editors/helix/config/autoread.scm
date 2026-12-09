;; reloads buffers whose file changed on disk, so edits made outside helix,
;; by agents, formatters or git, show up without a manual :reload. a buffer
;; with unsaved changes is never reloaded.

(require "helix/editor.scm")
(require "helix/misc.scm")
(require-builtin steel/filesystem)
(require-builtin steel/time)

(provide autoread-start!)

(define (file-modified-time path)
  (with-handler (lambda (_) #f) (fs-metadata-modified (file-metadata path))))

(define (reload-if-changed! doc)
  (define path (editor-document->path doc))
  (when (and path (not (editor-document-dirty? doc)))
    (define modified (file-modified-time path))
    ;; a reload re-reads the file's mtime into last-saved, so an unchanged
    ;; file compares equal on the next pass and isn't reloaded again.
    (when (and modified (system-time<? (editor-document-last-saved doc) modified))
      (editor-document-reload doc))))

(define (reload-changed!)
  (for-each reload-if-changed! (editor-all-documents)))

(define (poll! interval-ms)
  (enqueue-thread-local-callback-with-delay interval-ms
                                            (lambda ()
                                              (reload-changed!)
                                              (poll! interval-ms))))

;; polling covers writes while helix keeps focus, such as an agent in a
;; neighbouring pane. the focus hook catches up at once on return.
(define (autoread-start! [interval-ms 1000])
  (register-hook! 'terminal-focus-gained reload-changed!)
  (poll! interval-ms))
