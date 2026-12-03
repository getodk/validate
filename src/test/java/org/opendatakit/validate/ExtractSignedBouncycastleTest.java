package org.opendatakit.validate;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.is;
import static org.javarosa.test.XFormsElement.body;
import static org.javarosa.test.XFormsElement.data;
import static org.javarosa.test.XFormsElement.html;
import static org.javarosa.test.XFormsElement.head;
import static org.javarosa.test.XFormsElement.input;
import static org.javarosa.test.XFormsElement.mainInstance;
import static org.javarosa.test.XFormsElement.title;
import static org.javarosa.test.XFormsElement.model;
import static org.javarosa.test.XFormsElement.t;
import static org.javarosa.test.BindBuilderXFormsElement.bind;

import org.bouncycastle.crypto.signers.Ed25519Signer;
import org.javarosa.test.Scenario;
import org.junit.Test;

public class ExtractSignedBouncycastleTest {
    @Test
    public void supportsExtractSigned() {
        assertThat(
            Ed25519Signer.class.getProtectionDomain().getCodeSource().getLocation(),
            is(FormValidator.class.getProtectionDomain().getCodeSource().getLocation())
        );

        Scenario scenario = Scenario.init(
            html(
                head(
                    title("Extract signed"),
                    model(
                        mainInstance(
                            data(
                                t("contents",
                                "87AqFv8+vpilxeurM6DiYwoTFOi3+20zvpreYQ7eopZep/WWUGvf4MDC2kzlUxuABEWYIDkM/C7Xlzp9X6cjA3JlYWwgZ2VudWluZSBkYXRh"),
                                t("extracted")
                            )
                        ),
                        bind("/data/contents").type("string"),
                        bind("/data/extracted").type("string")
                            .calculate("extract-signed(/data/contents, 'LI4AwlNC/pqnuKjOJy5KrgBljNzfy21bCT+Cx6eRtvo=')")
                    )
                ),
                body(
                    input("/data/contents")
                )
            )
        );
        assertThat(scenario.answerOf("/data/contents").getValue(),
            is("87AqFv8+vpilxeurM6DiYwoTFOi3+20zvpreYQ7eopZep/WWUGvf4MDC2kzlUxuABEWYIDkM/C7Xlzp9X6cjA3JlYWwgZ2VudWluZSBkYXRh"));
        assertThat(scenario.answerOf("/data/extracted").getValue(), is("real genuine data"));
    }
}