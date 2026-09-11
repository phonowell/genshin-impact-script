#Requires AutoHotkey v2.0

RegisterCaptureTests(runner) {
    runner.Add("CaptureService drops stale bitmap when capture fails", TestCaptureDropsStaleBitmap)
    runner.Add("CaptureService GetColor strips the alpha channel", TestCaptureGetColorMasksAlpha)
    runner.Add("ColorService resolves percent points against client bounds", TestColorServiceUsesClientBounds)
    runner.Add("ColorService prefers bitmap colors over live pixels", TestColorServicePrefersBitmap)
}

TestCaptureDropsStaleBitmap() {
    window := FakeWindowService()
    backend := FakeGdipBackend()
    capture := CaptureService(window, FakeLogger(), backend)

    Assert.True(capture.Refresh(), "Expected first refresh to succeed")
    Assert.True(capture.HasBitmap(), "Expected bitmap after refresh")

    backend.nextBitmap := 0
    Assert.False(capture.Refresh(), "Expected refresh to fail without a bitmap")
    Assert.False(capture.HasBitmap(), "Expected stale bitmap to be disposed")
    Assert.Equal(1, backend.disposed.Length)
}

TestCaptureGetColorMasksAlpha() {
    window := FakeWindowService()
    backend := FakeGdipBackend()
    capture := CaptureService(window, FakeLogger(), backend)

    capture.Refresh()
    backend.pixels["5,7"] := 0x80A1B2C3

    Assert.Equal(0xA1B2C3, capture.GetColor(Map("x", 5, "y", 7)))
}

TestColorServiceUsesClientBounds() {
    window := FakeWindowService()
    window.bounds := Map("x", 10, "y", 40, "width", 1680, "height", 950)
    window.clientBounds := Map("x", 10, "y", 40, "width", 1600, "height", 900)

    color := ColorService(window, FakeCaptureService(), FakeLogger())
    point := color.ResolvePoint(["50%", "50%"])

    Assert.Equal(800, point["x"])
    Assert.Equal(450, point["y"])
}

TestColorServicePrefersBitmap() {
    window := FakeWindowService()
    capture := FakeCaptureService()
    capture.hasBitmap := true
    capture.colors["10,10"] := 0x112233

    color := ColorService(window, capture, FakeLogger())
    Assert.Equal(0x112233, color.GetColor([10, 10]))
}
