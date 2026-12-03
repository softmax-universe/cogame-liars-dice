## The bundled model player's Chat Completions request must route through the
## hosted sidecar for models that accept no sampling parameters (Claude Haiku
## 5.5): no temperature unless the operator sets one, and reasoning disabled.

const LiarsDicePlayerUnderTest = true
include "../src/liars_dice_player"

proc withEnv(name, value: string) =
  if value.len > 0: putEnv(name, value) else: delEnv(name)

block hostedDefault:
  withEnv("COWORLD_LLM_ENDPOINT", "http://127.0.0.1:9100/")
  withEnv("OPENAI_BASE_URL", "")
  withEnv("OPENAI_API_KEY", "")
  withEnv("OPENROUTER_API_KEY", "")
  withEnv("COWORLD_LLM_TEMPERATURE", "")
  withEnv("COWORLD_LLM_MODEL", "")
  let transport = loadModelTransport()
  doAssert transport.url == "http://127.0.0.1:9100/v1/chat/completions"
  doAssert transport.model == "anthropic/claude-haiku-5.5"
  let body = chatRequestBody(transport, 900, "rules", "view")
  doAssert body["model"].getStr() == "anthropic/claude-haiku-5.5"
  doAssert body["max_tokens"].getInt() == 900
  doAssert not body.hasKey("temperature")
  doAssert not body.hasKey("top_p")
  doAssert body["reasoning"] == %*{"enabled": false}
  doAssert body["messages"][0]["role"].getStr() == "system"
  doAssert body["messages"][1]["content"].getStr() == "view"

block explicitTemperature:
  withEnv("COWORLD_LLM_TEMPERATURE", "0")
  let body = chatRequestBody(loadModelTransport(), 900, "rules", "view")
  doAssert body["temperature"].getFloat() == 0
  withEnv("COWORLD_LLM_TEMPERATURE", "1.5")
  doAssertRaises(ValueError): discard loadModelTransport()
  withEnv("COWORLD_LLM_TEMPERATURE", "")

block plainOpenAiCompatible:
  withEnv("COWORLD_LLM_ENDPOINT", "")
  withEnv("OPENAI_BASE_URL", "http://127.0.0.1:9200/v1")
  let transport = loadModelTransport()
  doAssert transport.url == "http://127.0.0.1:9200/v1/chat/completions"
  let body = chatRequestBody(transport, 900, "rules", "view")
  doAssert not body.hasKey("reasoning")
  doAssert not body.hasKey("temperature")

block thinkingPartFirst:
  let choice = %*{"message": {"role": "assistant", "content": [
    {"type": "thinking", "thinking": "{\"action\":\"challenge\"}"},
    {"type": "text", "text": "{\"action\":\"bid\",\"quantity\":3,\"face\":2}"}]}}
  doAssert extractMessageText(choice) == "{\"action\":\"bid\",\"quantity\":3,\"face\":2}"

echo "player chat request shape passed"
