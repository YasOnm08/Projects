from ollama import AsyncClient

SYSTEM_PROMPT = "You are a helpful assistant. You get to the point. You do not only fulfill tasks but can also chat with the user."


async def stream_chat(prompt: str, history: list = None, system_prompt: str = None):
    messages = [{"role": "system", "content": system_prompt or SYSTEM_PROMPT}]

    if history:
        for msg in history:
            if msg.get("text", "").strip():
                messages.append({"role": msg["role"], "content": msg["text"]})

    messages.append({"role": "user", "content": prompt})

    async for chunk in await AsyncClient().chat(
        model="phi4-mini",
        messages=messages,
        stream=True,
    ):
        yield chunk
