library(GenomicDataCommons)
context('data handling')

case_ids <- cases() |> results(size=10) |> ids()

test_that("manifest files", {
    m <- manifest(files(), size = 10)
    expect_identical(nrow(m), 10L)
    expect_true(ncol(m) > 5)
})

test_that("write_manifest", {
    m = files() |> manifest(size=10)
    tf = tempfile()
    write_manifest(m, tf)
    expect_true(file.exists(tf))
    unlink(tf)
})

test_that("gdcdata", {
    d = tempfile()
    if (!dir.exists(d))
        dir.create(d)
    gdc_set_cache(d)
    
    few_file_ids = files() |>
        filter( ~ cases.project.project_id == 'TCGA-SARC' &
            data_type == 'Copy Number Segment' &
            analysis.workflow_type == 'DNAcopy') |> results(size=2) |> ids()

    res = gdcdata(few_file_ids)
    expect_length(res, 2)
    expect_named(res)
    unlink(d, recursive = TRUE)
})

test_that("gdcdata returns cached files without asking GDC", {
    old = gdc_cache()
    d = tempfile()
    gdc_set_cache(d, verbose = FALSE, create_without_asking = TRUE)
    on.exit({
        gdc_set_cache(old, verbose = FALSE)
        unlink(d, recursive = TRUE)
    })
    # GDC doesn't know this id, so only the cache can answer
    dir.create(file.path(d, "fake-uuid", "logs"), recursive = TRUE)
    f = file.path(d, "fake-uuid", "data.txt")
    file.create(f, file.path(d, "fake-uuid", "annotations.txt"))
    expect_identical(gdcdata("fake-uuid"), c("fake-uuid" = f))

    # an unfinished download is not a cache hit
    file.rename(f, paste0(f, ".partial"))
    expect_true(is.na(GenomicDataCommons:::.gdc_cached_files("fake-uuid")))
})

test_that("use_cached = FALSE downloads again", {
    old = gdc_cache()
    d = tempfile()
    gdc_set_cache(d, verbose = FALSE, create_without_asking = TRUE)
    on.exit({
        gdc_set_cache(old, verbose = FALSE)
        unlink(d, recursive = TRUE)
    })
    id = files() |>
        filter( ~ access == 'open' & file_size < 20000) |>
        results(size = 1) |> ids()
    f = gdcdata(id, progress = FALSE)
    original = readLines(f, warn = FALSE)
    writeLines("changed", f)
    expect_identical(readLines(gdcdata(id, progress = FALSE)), "changed")
    gdcdata(id, use_cached = FALSE, progress = FALSE)
    expect_identical(readLines(f, warn = FALSE), original)
})
