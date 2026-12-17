package example.signal

import kotlin.test.Test
import kotlin.test.assertEquals

class PulseCopyTest {
    private val copy = PulseCopy()

    @Test
    fun formatsInitialAndSampledSteps() {
        assertEquals("Kotlin/Native signal: 0", copy.caption(0))
        assertEquals("Kotlin/Native signal: 21", copy.caption(3))
    }

    @Test
    fun clampsOutOfRangeSteps() {
        assertEquals("Kotlin/Native signal: 0", copy.caption(-1))
        assertEquals("Kotlin/Native signal: 63", copy.caption(10))
    }
}
