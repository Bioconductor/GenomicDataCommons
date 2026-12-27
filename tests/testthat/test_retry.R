context('request retries')

test_that("requests retry rate limits and server errors, not caller mistakes", {
    testthat::local_mocked_bindings(
        RETRY = function(..., terminate_on) terminate_on,
        .package = "GenomicDataCommons"
    )
    gives_up_on <- GenomicDataCommons:::.gdc_request("GET", "https://example.org")
    expect_false(any(c(408, 429, 500, 502, 503, 504) %in% gives_up_on))
    expect_true(all(c(400, 401, 403, 404) %in% gives_up_on))
})
