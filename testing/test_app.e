note
	description: "Test application for SIMPLE_WEB"
	author: "Larry Rix"

class
	TEST_APP

create
	make

feature {NONE} -- Initialization

	make
			-- Run the tests.
		do
			print ("Running SIMPLE_WEB tests...%N%N")
			passed := 0
			failed := 0

			run_lib_tests
			run_middleware_tests
			run_sanitizer_tests
			run_router_tests
			run_route_tests
			run_streaming_and_peer_tests
			run_request_header_tests
			run_bind_address_tests
			run_web_safety_tests
			run_resilience_tests

			run_autotest_sets
			print ("%N========================%N")
			print ("Results: " + passed.out + " passed, " + failed.out + " failed%N")

			if failed > 0 then
				print ("TESTS FAILED%N")
			else
				print ("ALL TESTS PASSED%N")
			end
		end

	run_autotest_sets
			-- The tests in the AutoTest sets no runner here called (port-coordination #17),
			-- through AutoTest's evaluator.
		local
			l_sets: AUTOTEST_SETS_RUNNER
		do
			create l_sets
			l_sets.run_all
			passed := passed + l_sets.passed
			failed := failed + l_sets.failed
		end

feature {NONE} -- Test Runners

	run_lib_tests
			-- Run core library tests.
		do
			print ("=== LIB_TESTS ===%N")
			create lib_tests
			-- Request creation tests
			run_test (agent lib_tests.test_make_get_request, "test_make_get_request")
			run_test (agent lib_tests.test_make_post_request, "test_make_post_request")
			run_test (agent lib_tests.test_make_put_request, "test_make_put_request")
			run_test (agent lib_tests.test_make_delete_request, "test_make_delete_request")
			-- Request header tests
			run_test (agent lib_tests.test_with_header, "test_with_header")
			run_test (agent lib_tests.test_with_json_content_type, "test_with_json_content_type")
			run_test (agent lib_tests.test_with_bearer_token, "test_with_bearer_token")
			-- Request body tests
			run_test (agent lib_tests.test_with_body, "test_with_body")
			-- Response creation tests
			run_test (agent lib_tests.test_response_make, "test_response_make")
			run_test (agent lib_tests.test_response_is_success, "test_response_is_success")
			run_test (agent lib_tests.test_response_is_client_error, "test_response_is_client_error")
			run_test (agent lib_tests.test_response_is_server_error, "test_response_is_server_error")
			-- Client tests
			run_test (agent lib_tests.test_client_make, "test_client_make")
			run_test (agent lib_tests.test_hybrid_output_bytes_utf_8, "test_hybrid_output_bytes_utf_8")
		end

	run_middleware_tests
			-- Run middleware pipeline tests.
		do
			print ("%N=== TEST_MIDDLEWARE ===%N")
			create middleware_tests
			-- Pipeline tests
			run_test (agent middleware_tests.test_empty_pipeline_runs_handler, "test_empty_pipeline_runs_handler")
			run_test (agent middleware_tests.test_single_middleware_runs, "test_single_middleware_runs")
			run_test (agent middleware_tests.test_middleware_chain_order, "test_middleware_chain_order")
			run_test (agent middleware_tests.test_middleware_can_short_circuit, "test_middleware_can_short_circuit")
			-- Logging middleware tests
			run_test (agent middleware_tests.test_logging_middleware_name, "test_logging_middleware_name")
			run_test (agent middleware_tests.test_logging_middleware_continues_chain, "test_logging_middleware_continues_chain")
			-- CORS middleware tests
			run_test (agent middleware_tests.test_cors_middleware_name, "test_cors_middleware_name")
			run_test (agent middleware_tests.test_cors_allow_all_by_default, "test_cors_allow_all_by_default")
			run_test (agent middleware_tests.test_cors_specific_origin, "test_cors_specific_origin")
			run_test (agent middleware_tests.test_cors_multiple_origins, "test_cors_multiple_origins")
			-- Auth middleware tests
			run_test (agent middleware_tests.test_auth_middleware_name, "test_auth_middleware_name")
			run_test (agent middleware_tests.test_auth_can_exclude_paths, "test_auth_can_exclude_paths")
		end

	run_sanitizer_tests
			-- Run input sanitization tests.
		do
			print ("%N=== TEST_SANITIZER ===%N")
			create sanitizer_tests
			-- HTML sanitization
			run_test (agent sanitizer_tests.test_sanitize_html_basic, "test_sanitize_html_basic")
			run_test (agent sanitizer_tests.test_sanitize_html_script_tag, "test_sanitize_html_script_tag")
			run_test (agent sanitizer_tests.test_strip_html_tags, "test_strip_html_tags")
			-- Path parameter sanitization
			run_test (agent sanitizer_tests.test_sanitize_path_traversal, "test_sanitize_path_traversal")
			run_test (agent sanitizer_tests.test_sanitize_path_backslash, "test_sanitize_path_backslash")
			run_test (agent sanitizer_tests.test_is_safe_path_parameter, "test_is_safe_path_parameter")
			-- Header sanitization
			run_test (agent sanitizer_tests.test_sanitize_header_crlf, "test_sanitize_header_crlf")
			run_test (agent sanitizer_tests.test_is_safe_header, "test_is_safe_header")
			-- SQL sanitization
			run_test (agent sanitizer_tests.test_escape_sql_quotes, "test_escape_sql_quotes")
			-- JSON sanitization
			run_test (agent sanitizer_tests.test_sanitize_json_string, "test_sanitize_json_string")
			-- Length validation
			run_test (agent sanitizer_tests.test_truncate, "test_truncate")
			run_test (agent sanitizer_tests.test_is_within_length, "test_is_within_length")
			-- Combined sanitization
			run_test (agent sanitizer_tests.test_sanitize_user_input, "test_sanitize_user_input")
		end

	run_router_tests
			-- Run router tests.
		do
			print ("%N=== TEST_SIMPLE_WEB_SERVER_ROUTER ===%N")
			create router_tests
			run_test (agent router_tests.test_add_route, "test_add_route")
			run_test (agent router_tests.test_find_exact_route, "test_find_exact_route")
			run_test (agent router_tests.test_find_parameterized_route, "test_find_parameterized_route")
			run_test (agent router_tests.test_find_no_match, "test_find_no_match")
			run_test (agent router_tests.test_route_priority, "test_route_priority")
			run_test (agent router_tests.test_clear_routes, "test_clear_routes")
		end

	run_route_tests
			-- Run route pattern matching tests.
		do
			print ("%N=== TEST_SIMPLE_WEB_SERVER_ROUTE ===%N")
			create route_tests
			run_test (agent route_tests.test_exact_path_match, "test_exact_path_match")
			run_test (agent route_tests.test_path_with_parameter, "test_path_with_parameter")
			run_test (agent route_tests.test_multiple_parameters, "test_multiple_parameters")
			run_test (agent route_tests.test_extract_single_parameter, "test_extract_single_parameter")
			run_test (agent route_tests.test_extract_multiple_parameters, "test_extract_multiple_parameters")
			run_test (agent route_tests.test_root_path, "test_root_path")
			run_test (agent route_tests.test_method_case_insensitive, "test_method_case_insensitive")
			run_test (agent route_tests.test_trailing_slash_handling, "test_trailing_slash_handling")
		end

	run_resilience_tests
			-- Run resilience pattern tests.
		do
			print ("%N=== TEST_RESILIENCE ===%N")
			create resilience_tests
			-- Circuit breaker tests
			run_test (agent resilience_tests.test_circuit_breaker_initial_state, "test_circuit_breaker_initial_state")
			run_test (agent resilience_tests.test_circuit_breaker_opens_after_threshold, "test_circuit_breaker_opens_after_threshold")
			run_test (agent resilience_tests.test_circuit_breaker_success_resets_count, "test_circuit_breaker_success_resets_count")
			run_test (agent resilience_tests.test_circuit_breaker_state_name, "test_circuit_breaker_state_name")
			run_test (agent resilience_tests.test_circuit_breaker_force_open, "test_circuit_breaker_force_open")
			run_test (agent resilience_tests.test_circuit_breaker_force_closed, "test_circuit_breaker_force_closed")
			run_test (agent resilience_tests.test_circuit_breaker_reset, "test_circuit_breaker_reset")
			-- Bulkhead tests
			run_test (agent resilience_tests.test_bulkhead_initial_state, "test_bulkhead_initial_state")
			run_test (agent resilience_tests.test_bulkhead_acquire_release, "test_bulkhead_acquire_release")
			run_test (agent resilience_tests.test_bulkhead_rejects_when_full, "test_bulkhead_rejects_when_full")
			run_test (agent resilience_tests.test_bulkhead_utilization, "test_bulkhead_utilization")
			run_test (agent resilience_tests.test_bulkhead_statistics, "test_bulkhead_statistics")
			run_test (agent resilience_tests.test_bulkhead_release_if_held, "test_bulkhead_release_if_held")
			-- Policy tests
			run_test (agent resilience_tests.test_policy_default_state, "test_policy_default_state")
			run_test (agent resilience_tests.test_policy_builder_fluent, "test_policy_builder_fluent")
			run_test (agent resilience_tests.test_policy_with_retry, "test_policy_with_retry")
			run_test (agent resilience_tests.test_policy_with_circuit_breaker, "test_policy_with_circuit_breaker")
			run_test (agent resilience_tests.test_policy_with_bulkhead, "test_policy_with_bulkhead")
			run_test (agent resilience_tests.test_policy_with_timeout, "test_policy_with_timeout")
			run_test (agent resilience_tests.test_policy_with_fallback_value, "test_policy_with_fallback_value")
			run_test (agent resilience_tests.test_policy_execute_success, "test_policy_execute_success")
			run_test (agent resilience_tests.test_policy_execute_with_retry, "test_policy_execute_with_retry")
		end

	run_streaming_and_peer_tests
			-- Run streaming response + peer address tests.
		do
			print ("%N=== TEST_STREAMING_AND_PEER ===%N")
			create streaming_tests
			run_test (agent streaming_tests.test_remote_address_empty_by_default, "test_remote_address_empty_by_default")
			run_test (agent streaming_tests.test_remote_address_reports_mock_peer, "test_remote_address_reports_mock_peer")
			run_test (agent streaming_tests.test_stream_head_sets_status_type_and_streaming, "test_stream_head_sets_status_type_and_streaming")
			run_test (agent streaming_tests.test_chunks_append_in_order_and_stream_stays_open, "test_chunks_append_in_order_and_stream_stays_open")
			run_test (agent streaming_tests.test_empty_chunk_changes_nothing, "test_empty_chunk_changes_nothing")
		end

	run_request_header_tests
			-- Run request header lookup tests.
		do
			print ("%N=== TEST_REQUEST_HEADERS ===%N")
			create request_header_tests
			run_test (agent request_header_tests.test_hyphenated_header_reads_back, "test_hyphenated_header_reads_back")
			run_test (agent request_header_tests.test_header_name_spellings_agree, "test_header_name_spellings_agree")
			run_test (agent request_header_tests.test_underscore_name_reads_hyphenated_header, "test_underscore_name_reads_hyphenated_header")
			run_test (agent request_header_tests.test_authorization_unchanged, "test_authorization_unchanged")
			run_test (agent request_header_tests.test_absent_header_is_void, "test_absent_header_is_void")
			run_test (agent request_header_tests.test_meta_name_is_the_cgi_spelling, "test_meta_name_is_the_cgi_spelling")
			run_test (agent request_header_tests.test_meta_variable_name_prefixes_all_but_the_content_pair, "test_meta_variable_name_prefixes_all_but_the_content_pair")
			run_test (agent request_header_tests.test_content_type_reads_through_header, "test_content_type_reads_through_header")
			run_test (agent request_header_tests.test_content_length_reports_mock_body, "test_content_length_reports_mock_body")
		end

	run_bind_address_tests
			-- Run bind-address (listening interface) tests.
		do
			print ("%N=== TEST_BIND_ADDRESS ===%N")
			create bind_address_tests
			run_test (agent bind_address_tests.test_bind_address_is_handed_to_the_connector, "test_bind_address_is_handed_to_the_connector")
			run_test (agent bind_address_tests.test_no_bind_address_leaves_every_interface, "test_no_bind_address_leaves_every_interface")
			run_test (agent bind_address_tests.test_the_port_option_still_stands_beside_the_address, "test_the_port_option_still_stands_beside_the_address")
			run_test (agent bind_address_tests.test_a_later_address_replaces_the_earlier_one, "test_a_later_address_replaces_the_earlier_one")
		end

	run_web_safety_tests
			-- Run the 2026-11-22 safety tests (static paths, quick binding, hybrid client).
		do
			print ("%N=== TEST_WEB_SAFETY ===%N")
			create web_safety_tests
			run_test (agent web_safety_tests.test_static_path_accepts_ordinary_files, "test_static_path_accepts_ordinary_files")
			run_test (agent web_safety_tests.test_static_path_refuses_escapes, "test_static_path_refuses_escapes")
			run_test (agent web_safety_tests.test_static_path_refuses_device_names, "test_static_path_refuses_device_names")
			run_test (agent web_safety_tests.test_static_file_path_uses_platform_separator, "test_static_file_path_uses_platform_separator")
			run_test (agent web_safety_tests.test_quick_listens_on_this_machine_by_default, "test_quick_listens_on_this_machine_by_default")
			run_test (agent web_safety_tests.test_quick_every_interface_only_on_request, "test_quick_every_interface_only_on_request")
			run_test (agent web_safety_tests.test_quoted_argument_follows_windows_rules, "test_quoted_argument_follows_windows_rules")
			run_test (agent web_safety_tests.test_hybrid_refuses_unsafe_urls, "test_hybrid_refuses_unsafe_urls")
			run_test (agent web_safety_tests.test_hybrid_refuses_unsafe_headers, "test_hybrid_refuses_unsafe_headers")
			run_test (agent web_safety_tests.test_curl_command_shape, "test_curl_command_shape")
			run_test (agent web_safety_tests.test_hybrid_safe_request_runs_curl, "test_hybrid_safe_request_runs_curl")
		end

feature {NONE} -- Implementation

	lib_tests: LIB_TESTS
	middleware_tests: TEST_MIDDLEWARE
	sanitizer_tests: TEST_SANITIZER
	router_tests: TEST_SIMPLE_WEB_SERVER_ROUTER
	route_tests: TEST_SIMPLE_WEB_SERVER_ROUTE
	resilience_tests: TEST_RESILIENCE
	streaming_tests: TEST_STREAMING_AND_PEER
	request_header_tests: TEST_REQUEST_HEADERS
	bind_address_tests: TEST_BIND_ADDRESS
	web_safety_tests: TEST_WEB_SAFETY

	passed: INTEGER
	failed: INTEGER

	run_test (a_test: PROCEDURE; a_name: STRING)
			-- Run a single test and update counters.
		local
			l_retried: BOOLEAN
		do
			if not l_retried then
				a_test.call (Void)
				print ("  PASS: " + a_name + "%N")
				passed := passed + 1
			end
		rescue
			print ("  FAIL: " + a_name + "%N")
			failed := failed + 1
			l_retried := True
			retry
		end

end
