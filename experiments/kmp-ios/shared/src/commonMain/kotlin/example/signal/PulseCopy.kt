package example.signal

class PulseCopy {
    fun caption(step: Int): String = "Kotlin/Native signal: ${step.coerceIn(0, 9) * 7}"
}
