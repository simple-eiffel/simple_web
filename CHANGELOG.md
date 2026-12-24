# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.6.1] - 2026-12-24

### Fixed
- `SIMPLE_WEB_SERVER_REQUEST.body` returned only the first piece of a body that arrived in several (any long
  body over a slow connection). It now reads on until `content_length` is reached or the client stops.

## [0.6.0] - 2026-11-22

### Security
- `SIMPLE_WEB_QUICK.serve_files` could serve files outside its folder: the request path was pasted onto the
  folder unchecked, so `/../../<file>` escaped it. Every path must now pass `is_safe_static_path` (rooted;
  no empty, `.`-led or `.`/space-ended segment; no `\`, `:`, control character or Windows device name),
  checked at run time in every build; a refused path gets the same 404 as a missing file and is no longer
  echoed back. Files are joined with the platform's own separator (`static_file_path`), so it also works
  off Windows.
- `SIMPLE_WEB_QUICK` now listens on 127.0.0.1 by default. `set_bind_address` names another address and
  `listen_on_every_interface` restores 0.0.0.0. `SIMPLE_WEB_SERVER` gains `set_bind_address` (same
  mechanism as `SIMPLE_WEB_HANDLER_SERVER`); its own default is unchanged.
- `SIMPLE_WEB_HYBRID_CLIENT`: a URL or header holding a space or quote became extra curl options (argument
  injection: `-o` writes a file, `--upload-file` sends one). URLs must pass `is_safe_url` and travel as
  `--url`; headers must pass `is_safe_header`; every argument is quoted by the Windows rules
  (`quoted_argument`); unsafe requests get 400 with no process started.

### Fixed
- The hybrid client's body now goes to curl on stdin (`--data-binary @-`), byte for byte. The old
  command-line escaping doubled every backslash, so a JSON `\n` arrived as `\\n`.
- Custom headers were sent with the value in place of the name.
- curl's "000" (no HTTP answer) violated `SIMPLE_WEB_RESPONSE.make`'s precondition; it is now 503 with
  "No HTTP answer: curl could not connect to the server".
- The client runs `curl`, not `curl.exe`, so it works on Linux and macOS too.

## [0.5.0] - 2026-10-09

### Changed
- `SIMPLE_WEB_HANDLER_SERVER.set_bind_address` takes `separate READABLE_STRING_8` and copies it. Under SCOOP
  a root creates the server `separate`, and naming its address from the root passed a root-processor string
  to a non-separate formal: VUAR(3), so a SCOOP program could not bind to loopback at all (found porting
  simple_scholar's bible_htmx). Callers holding an ordinary string are unaffected (simple_chat rebuilt clean).
  New query `is_bound_to (a_host)` states the postcondition across processors.

### Added
- `SIMPLE_WEB_SHARED.end_process (a_status)`: flush standard output and end the process. A SCOOP root that is
  done must call it, because a server started `separate` never leaves its accept loop and a process whose
  root merely returns keeps running and keeps its port. The SCOOP proof now uses it instead of its own `_exit`.
- SCOOP proof (`simple_web_scoop_tests`): a second server, its address named through a separate call, answers
  on 127.0.0.1 (17 checks, all pass).

### Fixed
- `wms_api`, `wms_api_tests`, `todo_api`, `todo_api_tests` targets compile again: un-renamed `al_` usages and
  a tuple label left over from the February naming rename in the WMS/todo API servers and worker simulator;
  unused locals removed.

## [0.4.2] - 2026-10-08

### Fixed
- `SIMPLE_WEB_HYBRID_CLIENT.output_bytes` always encodes the process output as UTF-8. simple_process
  1.1.0 decodes a child's UTF-8 output, so text such as "café" now arrives with every character below
  U+0100, and the old "narrow when it fits" branch turned "é" into the single byte E9 instead of C3 A9.
  `output_bytes` moved to an exported `Conversion` clause so a test can reach it
  (`test_hybrid_output_bytes_utf_8`).

## [0.4.1] - 2026-10-08

### Fixed
- Text damaged by the 2026-02-05/06 naming-standards rename is back to its original wording, taken from
  the rename commits' own diffs (36 lines, text only): the endpoint lists in `todo_web_api_server.e` and
  `wms_api_server.e` (`/api/l_todos`, `{l_sku}`, `l_locations/{l_wh_id}`, `{l_id}` ... read `/api/todos`,
  `{sku}`, `locations/{wh_id}`, `{id}` again), API examples (`l_json.` / `l_response.`), the Ollama client
  description (`a_localhost:11434`), and note and test descriptions.

## [0.4.0] - 2026-09-05

### Added

- **`SIMPLE_WEB_HANDLER_SERVER.set_bind_address (a_host)` and the `bind_address` query: a server can now say which interface it listens on.** Until now it could not. `make (a_port)` set the `port`, `max_concurrent_connections` and `verbose` service options and nothing else, so EWF's standalone launcher never received a `server_name`; `HTTPD_SERVER_I.new_listening_socket` then took its `make_server_by_port` branch and bound `0.0.0.0` - every interface on the machine - for every server this library has ever started. There was no way for a consumer to ask for anything narrower.

  `set_bind_address` records the address and sets the `server_name` service option, which `WSF_STANDALONE_SERVICE_LAUNCHER` hands to `HTTPD_CONFIGURATION.set_http_server_name`; `HTTPD_SERVER_I` resolves it through `INET_ADDRESS_FACTORY` and takes the `make_server_by_address_and_port` branch instead. `bind_address` answers `Void` when no address was named.

  Found on 2026-09-05 from the consuming side: simple_chat pinned `bind_address = "127.0.0.1"` in its configuration class, refused a `bind_address` key in `server.toml` with *"not configurable; the server always binds 127.0.0.1"*, and carried two invariants asserting it - and never handed the value to a transport that could accept one. The room was observed listening on `0.0.0.0:8090`. A contract on a configuration value is not enforcement at the socket, and the missing half was here.

### Changed

- **`make (a_port)` is unchanged, and the all-interfaces default is now documented as a choice rather than left as an accident.** A server that means to be reachable from the network still needs nothing extra; a server that means to be private must call `set_bind_address`. The class note, the README and this entry all say so in the same words. Consumers in the ecosystem at the time of the change: `simple_chat` (`CHAT_WEB_APP`, which now names the loopback address) and this library's own SCOOP proof (`testing/scoop/scoop_test_app.e`, which deliberately does not, and is the live demonstration of the default).

### Added (tests)

- `TEST_BIND_ADDRESS` (target `simple_web_tests`) reads the option table back through `service_options` - the very table `start` hands to `launch`: the address reaches `server_name`; a server built with `make` alone offers no `server_name` at all; naming an address disturbs neither `port` nor `max_concurrent_connections`; and a second call replaces the first. `BIND_TEST_HANDLER` is the minimal handler class those tests instantiate the generic with.

## [0.3.1] - 2026-09-02

### Fixed

- **`SIMPLE_WEB_SERVER_REQUEST.header` could never read a hyphenated header.** It built the CGI meta-variable name as `"HTTP_" + a_name.as_upper` and left the hyphens alone, so `header ("X-File-Name")` asked the connector for `HTTP_X-FILE-NAME` - a variable no connector sets. RFC 3875 s.4.1.18 spells that header `HTTP_X_FILE_NAME`, and EWF's standalone connector (`WGI_HTTPD_REQUEST_HANDLER`) builds its meta variables by exactly that rule. Every hyphenated header therefore came back `Void`: `X-Forwarded-For`, `X-Real-IP`, `User-Agent`, `Referer`, `X-API-Key` and any custom one. The bug has been present since `header` was written and stayed invisible because `Authorization` - the only header the library itself read through it - has no hyphen. Found on 2026-09-02 by Larry Rix while closing simple_chat's image upload, which had to work around it by asking for the meta spelling `"X_File_Name"` directly.

  The name is now normalized in one place, `meta_name`, used by every lookup: upper case, every hyphen an underscore. `header ("X-File-Name")`, `header ("x-file-name")` and `header ("X_File_Name")` all name the one header, so the simple_chat workaround keeps working and correct spellings start working. In-library consumers repaired by the same change: `SIMPLE_WEB_AUTH_MIDDLEWARE`'s API-key mode (`make_api_key ("X-API-Key", ...)` matched nothing, so every API key was rejected).

- **`header ("Content-Type")` and `header ("Content-Length")` were unreachable.** CGI gives those two meta variables no `HTTP_` prefix, and the accessor prefixed everything, so both always answered `Void`. `meta_variable_name` now applies the prefix to every header except `CONTENT_TYPE` and `CONTENT_LENGTH`. The dedicated `content_type` and `content_length` accessors were never affected - they go through WSF's own queries - so this changes nothing that previously worked.

### Added

- `SIMPLE_WEB_SERVER_REQUEST.meta_name` and `meta_variable_name`: the header-name-to-CGI-meta-variable mapping, now a named, contracted, testable query rather than an inline string concatenation.
- Vector tests. `TEST_REQUEST_HEADERS` (in the `simple_web_tests` target) covers the hyphenated header, the four spellings of one name, the underscore workaround, `Authorization` unchanged, an absent header answering `Void`, `Content-Type` through `header`, and both meta-name rules. The end-to-end proof over a real socket and EWF's real connector is the `/headers` route in the SCOOP suite, which sends `X-File-Name`, `X-Caption`, `Authorization`, `Content-Type` and `Content-Length` on the wire and checks what the handler can see. Both were RED before the fix and GREEN after.

### Changed

- `SIMPLE_WEB_SERVER_REQUEST.set_mock_header` now stores under the meta spelling, so a mock request answers a hyphenated name exactly as a real one does; its postcondition asserts the value reads back through `header`. Mock header keys are consequently spelled `X_FILE_NAME` rather than `X-FILE-NAME`; nothing in the ecosystem reads `mock_headers` directly.
- The SCOOP proof (`testing/scoop/scoop_test_app.e`) now flushes after every check and ends the process itself. Previously the root returned but the server's processor kept listening, so the process never exited and - with stdout redirected - the whole report stayed in an unflushed buffer. The suite is now runnable unattended and returns 0 or 1.

## [0.3.0] - 2026-09-01

> Heading reconstructed 2026-10-09. These entries sat under a second `[Unreleased]` heading although
> 0.3.1 shipped after them; they span commits d10451f ("simple_web 0.2.0: SCOOP mode", 2026-08-29) and
> 165bd5a (streaming and the peer address, 2026-09-01), plus older undated items at the end.

### Added
- Streaming responses: `SIMPLE_WEB_SERVER_RESPONSE.send_stream_head` (status + Content-Type + Cache-Control: no-cache + Connection: close, no Content-Length), `send_chunk` (write + flush, exceptions from a raising connector swallowed into `is_streaming := False`), `is_streaming`. Head once, chunks only after the head - contracted. Mock mode records the head in `mock_headers` and appends chunks to `mock_body`. Documented honestly: EWF's standalone connector never reports a hung-up client (socket errors are swallowed below WSF), so applications must bound a stream's lifetime.
- `SIMPLE_WEB_SERVER_REQUEST.remote_address`: the connection's peer IP (CGI `REMOTE_ADDR` meta variable), empty when the connector does not supply one; `mock_remote_address` + `set_mock_remote_address` for tests. Real-socket proof: `/peer` and `/stream` routes in the SCOOP suite.
- SCOOP mode. `SIMPLE_WEB_HANDLER_SERVER [H]` + `SIMPLE_WEB_REQUEST_HANDLER` + `SIMPLE_WEB_ROUTES`: the application supplies a handler *class*, instantiated per request on the request's processor, so no agent ever crosses a processor. `SIMPLE_WEB_SHARED` / `SIMPLE_WEB_SETTINGS`: process-wide strings through a `once ("PROCESS")` of separate type. Proof target `simple_web_scoop_tests` (`use="scoop"`): a real socket client, a shared value reaching a handler, a 404, two 2-second requests served concurrently by EWF's SCOOP connector pool.

### Changed
- `SIMPLE_WEB_SERVER`, `SIMPLE_WEB_SERVER_EXECUTION`, `SIMPLE_WEB_SERVER_ROUTER` and `SIMPLE_WEB_QUICK` moved to `src/server/thread/`, a cluster compiled only for `concurrency` thread/none: their `once ("PROCESS")` singletons of non-separate type are illegal under SCOOP (VFFD(8)) and their agent registration could not work there anyway. Thread-mode behaviour is unchanged.

### Fixed
- Compile fixes: object-test local names in the resilience middleware and static-file serving (`al_cb`, `al_p`, `al_bh`, `al_folder` were referenced by their un-prefixed names), a self-assignment in the middleware constructors that left the policy void, and `SIMPLE_WEB_SERVER_REQUEST.request_method` converting the WSF value with `to_string_8` (silences the obsolete `as_string_8` warning for every consumer)

### Changed
- Testing config updates, AutoTest fixes, .gitignore cleanup
- Add SCOOP concurrency capability
- Migrate to simple_testing library
- Add send_binary method for serving static files
- Remove redundant result_not_void postconditions
- Add comprehensive postconditions to core HTTP classes
- Add form data parsing and body caching to request class
- Add Todo API mock demonstrating simple_json friction fixes
- Add input sanitization and security improvements
- Add middleware docs to README, update AI productivity report

## [1.0.0] - 2025-12-08

### Added
- Initial release
- Core functionality implemented
- Test suite with comprehensive coverage
- Documentation and examples

[Unreleased]: https://github.com/simple-eiffel/simple_web/compare/v1.0.0...HEAD
[0.3.1]: https://github.com/simple-eiffel/simple_web/compare/v0.3.0...v0.3.1
[1.0.0]: https://github.com/simple-eiffel/simple_web/releases/tag/v1.0.0
