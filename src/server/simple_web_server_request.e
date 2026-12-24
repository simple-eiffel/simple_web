note
	description: "[
		Simple request wrapper for HTTP server requests.
		Provides clean API for accessing request data.
	]"
	author: "Larry Rix"
	date: "$Date$"
	revision: "$Revision$"

class
	SIMPLE_WEB_SERVER_REQUEST

create
	make,
	make_mock

feature {NONE} -- Initialization

	make (a_wsf_request: WSF_REQUEST)
			-- Initialize with underlying WSF request.
		require
			request_attached: a_wsf_request /= Void
		do
			wsf_request := a_wsf_request
			create path_parameters.make (5)
			create mock_headers.make (5)
			create mock_body.make_empty
			create mock_remote_address.make_empty
			is_mock := False
		ensure
			wsf_request_set: wsf_request = a_wsf_request
			not_mock: not is_mock
		end

	make_mock (a_method: STRING; a_path: STRING_32)
			-- Create mock request for testing (no underlying WSF request).
		require
			method_attached: a_method /= Void
			path_attached: a_path /= Void
		do
			mock_method := a_method
			mock_path := a_path
			create path_parameters.make (5)
			create mock_headers.make (5)
			create mock_body.make_empty
			create mock_remote_address.make_empty
			is_mock := True
		ensure
			is_mock: is_mock
			method_set: mock_method ~ a_method
			path_set: mock_path ~ a_path
		end

feature -- Access

	wsf_request: detachable WSF_REQUEST
			-- Underlying WSF request (Void in mock mode).

	is_mock: BOOLEAN
			-- Is this a mock request for testing?

	mock_method: detachable STRING
			-- Mock HTTP method (for testing).

	mock_path: detachable STRING_32
			-- Mock path (for testing).

	mock_headers: HASH_TABLE [STRING_8, STRING_8]
			-- Mock headers (for testing).

	mock_body: STRING_8
			-- Mock body content (for testing).

	method: STRING
			-- HTTP method (GET, POST, PUT, DELETE, etc.).
		do
			if is_mock and attached mock_method as al_l_method then
				Result := al_l_method
			elseif attached wsf_request as al_l_request then
				Result := al_l_request.request_method.to_string_8
			else
				create Result.make_empty
			end
		ensure
			result_attached: Result /= Void
		end

	path: STRING_32
			-- Request path (e.g., "/api/users/123").
		do
			if is_mock and attached mock_path as al_l_path then
				Result := al_l_path
			elseif attached wsf_request as al_l_request then
				Result := al_l_request.path_info
			else
				create Result.make_empty
			end
		ensure
			result_attached: Result /= Void
		end

	path_parameters: HASH_TABLE [STRING_32, STRING_32]
			-- Path parameters extracted from URL pattern.
			-- E.g., for pattern "/users/{id}" and path "/users/123", contains ["id" -> "123"].

	remote_address: STRING_8
			-- The connection's peer IP address as the underlying connector
			-- reports it (the CGI REMOTE_ADDR meta variable; EWF's standalone
			-- connector fills it from the socket's peer). Empty when the
			-- connector does not supply one. In mock mode: `mock_remote_address'.
		do
			if is_mock then
				Result := mock_remote_address.twin
			elseif attached wsf_request as al_l_request then
				Result := al_l_request.remote_addr.to_string_8
			else
				create Result.make_empty
			end
		ensure
			result_attached: Result /= Void
			mock_faithful: is_mock implies Result.same_string (mock_remote_address)
		end

	mock_remote_address: STRING_8
			-- Peer address reported in mock mode (empty by default).

feature -- Query Parameters

	query_parameter (a_name: READABLE_STRING_GENERAL): detachable STRING_32
			-- Get query parameter value by name (raw, unsanitized).
			-- Returns Void if not found.
			-- For sanitized access, use `safe_query_parameter'.
		require
			name_attached: a_name /= Void
		do
			if not is_mock and attached wsf_request as al_l_request then
				if attached al_l_request.query_parameter (a_name) as al_l_param then
					Result := al_l_param.string_representation.to_string_32
				end
			end
			-- Note: Mock mode doesn't support query parameters currently
		end

	safe_query_parameter (a_name: READABLE_STRING_GENERAL; a_max_length: INTEGER): detachable STRING_32
			-- Get sanitized query parameter value by name.
			-- HTML escapes and truncates to `a_max_length'.
			-- Returns Void if not found.
		require
			name_attached: a_name /= Void
			positive_length: a_max_length > 0
		do
			if attached query_parameter (a_name) as al_l_raw then
				Result := sanitizer.sanitize_user_input (al_l_raw, a_max_length)
			end
		ensure
			length_limited: attached Result implies Result.count <= a_max_length + 20
		end

	has_query_parameter (a_name: READABLE_STRING_GENERAL): BOOLEAN
			-- Does query parameter `a_name' exist?
		require
			name_attached: a_name /= Void
		do
			if not is_mock and attached wsf_request as al_l_request then
				Result := al_l_request.query_parameter (a_name) /= Void
			end
		end

feature -- Path Parameters

	path_parameter (a_name: READABLE_STRING_GENERAL): detachable STRING_32
			-- Get path parameter value by name (raw, unsanitized).
			-- Returns Void if not found.
			-- For sanitized access, use `safe_path_parameter'.
		require
			name_attached: a_name /= Void
		do
			Result := path_parameters.item (a_name.to_string_32)
		end

	safe_path_parameter (a_name: READABLE_STRING_GENERAL): detachable STRING_32
			-- Get sanitized path parameter value by name.
			-- Removes path traversal characters (.. / \).
			-- Returns Void if not found.
		require
			name_attached: a_name /= Void
		do
			if attached path_parameter (a_name) as al_l_raw then
				Result := sanitizer.sanitize_path_parameter (al_l_raw)
			end
		ensure
			sanitized: attached Result implies sanitizer.is_safe_path_parameter (Result)
		end

	has_path_parameter (a_name: READABLE_STRING_GENERAL): BOOLEAN
			-- Does path parameter `a_name' exist?
		require
			name_attached: a_name /= Void
		do
			Result := path_parameters.has (a_name.to_string_32)
		ensure
			definition: Result = path_parameters.has (a_name.to_string_32)
		end

feature -- Headers

	header (a_name: READABLE_STRING_GENERAL): detachable STRING_8
			-- Value of request header `a_name', or Void when the request does
			-- not carry it.
			-- The name is matched the way CGI spells a header as a meta
			-- variable (RFC 3875 s.4.1.18): case is ignored and `-' and `_'
			-- are the same character, so "X-File-Name", "x-file-name" and
			-- "X_File_Name" all name the one header sent as `X-File-Name'.
		require
			name_attached: a_name /= Void
		do
			if is_mock then
				Result := mock_headers.item (meta_name (a_name))
			elseif attached wsf_request as al_l_request then
				if attached al_l_request.meta_string_variable (meta_variable_name (a_name)) as al_l_value then
					Result := al_l_value.to_string_8
				end
			end
		end

	meta_name (a_name: READABLE_STRING_GENERAL): STRING_8
			-- Header name `a_name' in the CGI meta-variable spelling, without
			-- the "HTTP_" prefix: upper case, every hyphen an underscore.
			-- ("X-File-Name" -> "X_FILE_NAME"; "content-type" -> "CONTENT_TYPE".)
		require
			name_attached: a_name /= Void
		do
			Result := a_name.to_string_32.as_upper.to_string_8
			Result.replace_substring_all (Header_word_separator, Meta_word_separator)
		ensure
			result_attached: Result /= Void
			same_length: Result.count = a_name.count
			no_hyphen: not Result.has ('-')
			already_upper: Result.as_upper.same_string (Result)
		end

	meta_variable_name (a_name: READABLE_STRING_GENERAL): STRING_8
			-- The CGI meta variable a connector fills from header `a_name'.
			-- Every header takes the "HTTP_" prefix except the two the CGI
			-- specification names on their own - CONTENT_TYPE and
			-- CONTENT_LENGTH - which carry no prefix at all. EWF's standalone
			-- connector builds its meta variables by exactly this rule
			-- (WGI_HTTPD_REQUEST_HANDLER), so this is the name to ask it for.
		require
			name_attached: a_name /= Void
		do
			Result := meta_name (a_name)
			if not (Result.same_string (Meta_content_type) or Result.same_string (Meta_content_length)) then
				Result.prepend (Meta_http_prefix)
			end
		ensure
			result_attached: Result /= Void
			prefixed_unless_content_meta: Result.starts_with (Meta_http_prefix)
				or Result.same_string (Meta_content_type)
				or Result.same_string (Meta_content_length)
		end

	content_type: detachable STRING_8
			-- Content-Type header value.
		do
			if is_mock then
				Result := mock_headers.item (Meta_content_type)
			elseif attached wsf_request as al_l_request then
				if attached al_l_request.content_type as al_l_ct then
					Result := al_l_ct.string.to_string_8
				end
			end
		end

	content_length: NATURAL_64
			-- Content-Length header value.
		do
			if is_mock then
				Result := mock_body.count.to_natural_64
			elseif attached wsf_request as al_l_request then
				Result := al_l_request.content_length_value
			end
		end

feature -- Body

	body: STRING_8
			-- Request body as string (cached after first read): all that `content_length'
			-- promises, however many pieces it arrives in, or less if the client stops early.
			-- (One read answers with what is there already, so a body of more than one packet
			-- used to come back cut short.)
		local
			l_length: INTEGER
			l_is_over: BOOLEAN
		do
			if attached cached_body as al_l_cached then
				Result := al_l_cached
			elseif is_mock then
				Result := mock_body
				cached_body := Result
			elseif attached wsf_request as al_l_request then
				l_length := content_length.to_integer_32.max (0)
				create Result.make_empty
				from until l_is_over or Result.count >= l_length or else al_l_request.input.end_of_input loop
					al_l_request.input.read_string (l_length - Result.count)
					l_is_over := al_l_request.input.last_string.is_empty
					Result.append (al_l_request.input.last_string)
				end
				cached_body := Result
			else
				create Result.make_empty
				cached_body := Result
			end
		ensure
			result_attached: Result /= Void
			cached: cached_body /= Void
		end

	cached_body: detachable STRING_8
			-- Cached body content (stream can only be read once).

	body_as_json: detachable SIMPLE_JSON_OBJECT
			-- Parse body as JSON object.
			-- Returns Void if body is not valid JSON object.
		local
			l_json: SIMPLE_JSON
			l_body: STRING_8
		do
			l_body := body
			if not l_body.is_empty then
				create l_json
				if attached l_json.decode_payload (l_body) as l_value and then l_value.is_object then
					Result := l_value.as_object
				end
			end
		end

	form_data: HASH_TABLE [STRING_32, STRING_32]
			-- Parse URL-encoded form body into key-value pairs.
			-- Handles application/x-www-form-urlencoded format.
		local
			l_body: STRING_8
			l_pairs: LIST [STRING_8]
			l_parts: LIST [STRING_8]
			l_key, l_value: STRING_32
		do
			create Result.make (10)
			l_body := body
			if not l_body.is_empty then
				l_pairs := l_body.split ('&')
				across l_pairs as al_pair loop
					l_parts := al_pair.split ('=')
					if l_parts.count >= 1 then
						l_key := url_decode (l_parts.first)
						if l_parts.count >= 2 then
							l_value := url_decode (l_parts.i_th (2))
						else
							create l_value.make_empty
						end
						Result.force (l_value, l_key)
					end
				end
			end
		ensure
			result_attached: Result /= Void
		end

	form_parameter (a_name: READABLE_STRING_GENERAL): detachable STRING_32
			-- Get form parameter value by name.
			-- Returns Void if not found.
		require
			name_attached: a_name /= Void
		do
			Result := form_data.item (a_name.to_string_32)
		end

feature -- Status

	is_get: BOOLEAN
			-- Is this a GET request?
		do
			Result := method.is_case_insensitive_equal ("GET")
		ensure
			definition: Result = method.is_case_insensitive_equal ("GET")
		end

	is_post: BOOLEAN
			-- Is this a POST request?
		do
			Result := method.is_case_insensitive_equal ("POST")
		ensure
			definition: Result = method.is_case_insensitive_equal ("POST")
		end

	is_put: BOOLEAN
			-- Is this a PUT request?
		do
			Result := method.is_case_insensitive_equal ("PUT")
		ensure
			definition: Result = method.is_case_insensitive_equal ("PUT")
		end

	is_delete: BOOLEAN
			-- Is this a DELETE request?
		do
			Result := method.is_case_insensitive_equal ("DELETE")
		ensure
			definition: Result = method.is_case_insensitive_equal ("DELETE")
		end

	is_patch: BOOLEAN
			-- Is this a PATCH request?
		do
			Result := method.is_case_insensitive_equal ("PATCH")
		ensure
			definition: Result = method.is_case_insensitive_equal ("PATCH")
		end

feature {SIMPLE_WEB_DISPATCHER} -- Internal

	set_path_parameter (a_name, a_value: STRING_32)
			-- Set path parameter.
		require
			name_attached: a_name /= Void
			value_attached: a_value /= Void
		do
			path_parameters.force (a_value, a_name)
		ensure
			parameter_set: path_parameters.item (a_name) = a_value
		end

feature -- Mock Helpers

	set_mock_header (a_name: STRING_8; a_value: STRING_8)
			-- Set mock header for testing.
			-- Stored under the CGI meta spelling of `a_name', which is what
			-- `header' looks up, so a mock request answers a hyphenated name
			-- exactly as a real one does.
		require
			is_mock: is_mock
			name_attached: a_name /= Void
			value_attached: a_value /= Void
		do
			mock_headers.force (a_value, meta_name (a_name))
		ensure
			header_set: mock_headers.has (meta_name (a_name))
			readable_by_name: attached header (a_name) as al_read and then al_read.same_string (a_value)
		end

	set_mock_body (a_body: STRING_8)
			-- Set mock body for testing.
		require
			is_mock: is_mock
			body_attached: a_body /= Void
		do
			mock_body := a_body
		ensure
			body_set: mock_body = a_body
		end

	set_mock_remote_address (a_address: STRING_8)
			-- Report `a_address' as the peer address in mock mode.
		require
			is_mock: is_mock
			address_attached: a_address /= Void
		do
			mock_remote_address := a_address
		ensure
			address_set: mock_remote_address = a_address
		end

feature -- Constants

	Meta_http_prefix: STRING_8 = "HTTP_"
			-- What CGI puts in front of a request header's meta variable.

	Meta_content_type: STRING_8 = "CONTENT_TYPE"
			-- The Content-Type header's meta variable: no "HTTP_" prefix.

	Meta_content_length: STRING_8 = "CONTENT_LENGTH"
			-- The Content-Length header's meta variable: no "HTTP_" prefix.

	Header_word_separator: STRING_8 = "-"
			-- What separates the words of a header name on the wire.

	Meta_word_separator: STRING_8 = "_"
			-- What separates them in the meta-variable spelling.

feature {NONE} -- Implementation

	sanitizer: SIMPLE_WEB_SANITIZER
			-- Shared sanitizer instance.
		once
			create Result
		ensure
			result_attached: Result /= Void
		end

	url_decode (a_encoded: STRING_8): STRING_32
			-- Decode URL-encoded string (handles %XX and + for space).
		local
			i: INTEGER
			l_code: INTEGER
			l_hex: STRING_8
		do
			create Result.make (a_encoded.count)
			from i := 1 until i > a_encoded.count loop
				if a_encoded.item (i) = '%%' and then i + 2 <= a_encoded.count then
					l_hex := a_encoded.substring (i + 1, i + 2)
					if l_hex.count = 2 and then l_hex.item (1).is_hexa_digit and then l_hex.item (2).is_hexa_digit then
						l_code := hex_to_integer (l_hex)
						Result.append_character (l_code.to_character_32)
						i := i + 3
					else
						Result.append_character ('%%')
						i := i + 1
					end
				elseif a_encoded.item (i) = '+' then
					Result.append_character (' ')
					i := i + 1
				else
					Result.append_character (a_encoded.item (i))
					i := i + 1
				end
			end
		ensure
			result_attached: Result /= Void
		end

	hex_to_integer (a_hex: STRING_8): INTEGER
			-- Convert 2-character hex string to integer.
		require
			valid_hex: a_hex.count = 2
		local
			l_high, l_low: INTEGER
		do
			l_high := hex_digit_value (a_hex.item (1))
			l_low := hex_digit_value (a_hex.item (2))
			Result := l_high * 16 + l_low
		end

	hex_digit_value (a_c: CHARACTER): INTEGER
			-- Value of hex digit character.
		do
			inspect a_c
			when '0'..'9' then Result := a_c.code - ('0').code
			when 'a'..'f' then Result := a_c.code - ('a').code + 10
			when 'A'..'F' then Result := a_c.code - ('A').code + 10
			else Result := 0
			end
		end

invariant
	wsf_request_attached_or_mock: is_mock or wsf_request /= Void
	path_parameters_attached: path_parameters /= Void
	mock_headers_attached: mock_headers /= Void
	mock_remote_address_attached: mock_remote_address /= Void

note
	copyright: "Copyright (c) 2024-2025, Larry Rix"
	license: "MIT License"

end
